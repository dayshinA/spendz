import Foundation

/// Works out a statement's layout from the file itself, so no bank needs code of its own.
/// Looks at what the cells contain first, then at the headings, then at whether the balance adds up.
struct StatementFinder {
    private let rows: [[String]]
    private let headings: [String]
    private let dateColumn: Int
    private let decimalSeparator: Character
    private let calendar: Calendar
    private let country: Country

    /// Reads one or more files from the same account as a single statement.
    static func statement(
        in files: [StatementFile], country: Country, calendar: Calendar = .current, today: Date = .now
    ) throws(StatementProblem) -> Statement {
        let texts = files.compactMap { if case .text(let text) = $0 { text } else { nil } }
        let documents = files.compactMap { if case .pages(let pages) = $0 { pages } else { nil } }
        guard texts.isEmpty || documents.isEmpty else { throw .differentLayouts }

        let tables: [[[String]]]
        if documents.isEmpty {
            tables = texts.map { table(in: $0) }
            let headings = tables.map { table in
                headings(of: table, firstRow: table.firstIndex { isTransaction($0) })
            }
            guard Set(headings).count <= 1 else { throw .differentLayouts }
        } else {
            let pdf = PDFTable(documents: documents, country: country, calendar: calendar, today: today)
            guard !pdf.hasDifferentLayouts else { throw .differentLayouts }
            tables = pdf.tables
        }
        guard tables.allSatisfy({ $0.contains { isTransaction($0) } }),
              let finder = StatementFinder(table: joined(tables), country: country, calendar: calendar),
              var statement = finder.statement else { throw .notAStatement }
        statement.files = tables
        return statement
    }

    /// The text's rows, split by the separator that gives the most dates and amounts.
    private static func table(in text: String) -> [[String]] {
        // The start of the file is enough to choose the separator.
        let sample = String(text.prefix(20_000))
        let ranked = CSVReader.separators.map { separator in
            (separator, count: CSVReader.rows(from: sample, separator: separator).count { isTransaction($0) })
        }
        guard let best = ranked.max(by: { $0.count < $1.count }), best.count > 0 else { return [] }
        return CSVReader.rows(from: text, separator: best.0)
    }

    /// Statements can overlap, so a row that an earlier file already had is left out.
    private static func joined(_ tables: [[[String]]]) -> [[String]] {
        var seen: Set<[String]> = []
        return tables.flatMap { table in
            let new = table.filter { !seen.contains($0) }
            seen.formUnion(table)
            return new
        }
    }

    /// The row right above the first payment, unless it is too short to be headings.
    private static func headings(of table: [[String]], firstRow: Int?) -> [String] {
        guard let firstRow, firstRow > 0 else { return [] }
        let above = table[firstRow - 1]
        return above.count(where: { !$0.isEmpty }) >= 3 ? above.map { $0.lowercased() } : []
    }

    private init?(table: [[String]], country: Country, calendar: Calendar) {
        let candidates = table.filter { Self.isTransaction($0) }
        let width = candidates.map(\.count).max() ?? 0
        let dateCounts = (0..<width).map { column in candidates.count { StatementDate($0.cell(column)) != nil } }
        guard let most = dateCounts.max(), most >= 2, let dateColumn = dateCounts.firstIndex(of: most) else { return nil }
        let isRow = { (row: [String]) in Self.isTransaction(row) && StatementDate(row.cell(dateColumn)) != nil }
        let rows = table.filter(isRow)
        self.rows = rows
        self.dateColumn = dateColumn
        self.calendar = calendar
        self.country = country
        headings = Self.headings(of: table, firstRow: table.firstIndex(where: isRow))
        decimalSeparator = StatementAmount.decimalSeparator(in: rows.lazy.flatMap { row in
            row.filter { StatementDate($0) == nil }
        })
    }

    /// Whether a row has both a date and an amount.
    private static func isTransaction(_ row: [String]) -> Bool {
        guard let date = row.firstIndex(where: { StatementDate($0) != nil }) else { return false }
        return row.indices.contains { column in
            column != date && StatementDate(row[column]) == nil && isAmount(row[column])
        }
    }

    private static func isAmount(_ text: String) -> Bool {
        StatementAmount.parse(text, decimalSeparator: ".") != nil
            || StatementAmount.parse(text, decimalSeparator: ",") != nil
    }

    private var statement: Statement? {
        var doubts: Set<StatementDoubt> = []
        guard let money = moneyColumns(&doubts) else { return nil }
        let used = [dateColumn, money.amount, money.moneyIn].compactMap { $0 }
        guard let descriptionColumn = descriptionColumn(excluding: used) else { return nil }

        var layout = StatementLayout(
            dateColumn: dateColumn,
            descriptionColumn: descriptionColumn,
            amountColumn: money.amount,
            moneyInColumn: money.moneyIn,
            decimalSeparator: decimalSeparator
        )
        layout.dateOrder = dateOrder(&doubts)
        if money.moneyIn == nil {
            let amounts = amounts(in: money.amount)
            layout.directionColumn = amounts.contains { $0 ?? 0 < 0 } ? nil : directionColumn
            if layout.directionColumn == nil {
                layout.moneyOut = moneyOut(amounts, balanceColumn: money.balance, &doubts)
            }
        }
        return Statement(rows: rows, headings: headings, layout: layout, doubts: doubts, calendar: calendar)
    }

    // MARK: - Dates

    /// The order that gives real days on every row. Both can, when no day is above the 12th.
    private func dateOrder(_ doubts: inout Set<StatementDoubt>) -> DateOrder {
        let dates = rows.compactMap { StatementDate($0.cell(dateColumn)) }
        let dayFirst = dates.map { $0.date(order: .dayFirst, calendar: calendar) }
        let monthFirst = dates.map { $0.date(order: .monthFirst, calendar: calendar) }
        guard dayFirst != monthFirst else { return .dayFirst }
        let days = dayFirst.count { $0 != nil }
        let months = monthFirst.count { $0 != nil }
        if days != months { return days > months ? .dayFirst : .monthFirst }
        doubts.insert(.dateOrder)
        return country.dateOrder
    }

    // MARK: - Money

    private struct MoneyColumns {
        let amount: Int
        var moneyIn: Int?
        var balance: Int?
    }

    private func moneyColumns(_ doubts: inout Set<StatementDoubt>) -> MoneyColumns? {
        let numeric = numericColumns
        let balance = numeric.first { heading($0, hasAny: ["balance", "bal"]) }
        let others = numeric.filter { $0 != balance }
        let outs = others.filter { heading($0, hasAny: Self.moneyOutWords) }
        let ins = others.filter { heading($0, hasAny: ["credit", "in", "deposit", "deposits", "cr", "received", "credits", "receipts"]) }

        // One column headed "Debit/Credit" is in both.
        if let out = outs.first(where: { !ins.contains($0) }), let moneyIn = ins.first(where: { !outs.contains($0) }) {
            return MoneyColumns(amount: out, moneyIn: moneyIn, balance: balance)
        }
        // Money only came in, so the other column has a heading and no amounts.
        if outs.isEmpty, let moneyIn = ins.first,
           let out = headings.indices.first(where: { $0 != moneyIn && heading($0, hasAny: Self.moneyOutWords) }) {
            return MoneyColumns(amount: out, moneyIn: moneyIn, balance: balance)
        }
        if let amount = others.first(where: { heading($0, hasAny: ["amount", "value"]) }) ?? outs.first ?? ins.first {
            return MoneyColumns(amount: amount, balance: balance)
        }
        return moneyColumnsByValue(others, balance: balance, &doubts)
    }

    private static let moneyOutWords = ["debit", "out", "withdrawal", "withdrawals", "withdrawn", "dr", "spent", "debits", "payments"]

    /// For files with no headings, or with ones in another language.
    private func moneyColumnsByValue(
        _ columns: [Int], balance: Int?, _ doubts: inout Set<StatementDoubt>
    ) -> MoneyColumns? {
        guard let first = columns.first else { return nil }
        if columns.count == 1 { return MoneyColumns(amount: first, balance: balance) }

        // An amount that explains every change in another column has found the balance.
        for amount in columns {
            for candidate in columns where candidate != amount {
                if balanceSign(amounts(in: amount), balance: candidate) != nil {
                    return MoneyColumns(amount: amount, balance: candidate)
                }
            }
        }
        // Money in and money out: every row has one or the other, never both.
        for (index, one) in columns.enumerated() {
            for other in columns.dropFirst(index + 1) {
                let pairs = zip(amounts(in: one), amounts(in: other)).map { (abs($0 ?? 0), abs($1 ?? 0)) }
                guard pairs.allSatisfy({ ($0 == 0) != ($1 == 0) }), pairs.contains(where: { $0.0 != 0 }) else { continue }
                let changes = pairs.map { Optional($0.1 - $0.0) }
                for candidate in columns where candidate != one && candidate != other {
                    switch balanceSign(changes, balance: candidate) {
                    case .negative: return MoneyColumns(amount: one, moneyIn: other, balance: candidate)
                    case .positive: return MoneyColumns(amount: other, moneyIn: one, balance: candidate)
                    case nil: continue
                    }
                }
                doubts.insert(.columns)
                return MoneyColumns(amount: one, moneyIn: other)
            }
        }
        doubts.insert(.columns)
        return MoneyColumns(amount: columns.first { amounts(in: $0).contains { $0 ?? 0 < 0 } } ?? first)
    }

    /// Columns of amounts, leaving out account numbers, references, fees and foreign amounts.
    private var numericColumns: [Int] {
        let width = rows.map(\.count).max() ?? 0
        return (0..<width).filter { column in
            guard column != dateColumn, !heading(column, hasAny: Self.otherNumbers) else { return false }
            let filled = rows.map { $0.cell(column) }.filter { !$0.isEmpty }
            guard !filled.isEmpty, filled.allSatisfy({ StatementDate($0) == nil }) else { return false }
            let values = filled.compactMap { StatementAmount.parse($0, decimalSeparator: decimalSeparator) }
            // Some banks write a dash or a note where there is no amount.
            guard values.count * 10 >= filled.count * 8 else { return false }
            let isLongNumber = filled.allSatisfy { $0.count >= 6 && $0.allSatisfy(\.isASCIIDigit) }
            return !isLongNumber
        }
    }

    private static let otherNumbers = [
        "account", "sort", "number", "no", "reference", "ref", "id", "code", "card", "check", "cheque",
        "fee", "fees", "charge", "charges", "tax", "levy", "rate", "local", "foreign", "original",
    ]

    private func amounts(in column: Int) -> [Decimal?] {
        rows.map { StatementAmount.parse($0.cell(column), decimalSeparator: decimalSeparator) }
    }

    /// Whether a minus or a plus takes money off the balance. Nil when the balance doesn't follow the amounts.
    private func balanceSign(_ amounts: [Decimal?], balance column: Int) -> StatementLayout.MoneyOut? {
        let balances = self.amounts(in: column)
        let steps = rows.count - 1
        guard steps >= 2 else { return nil }
        // Newest or oldest first, and either sign.
        var matches = [0, 0, 0, 0]
        for index in 0..<steps {
            guard let before = balances[index], let after = balances[index + 1] else { continue }
            let oldestFirst = amounts[index + 1] ?? 0
            let newestFirst = amounts[index] ?? 0
            if after - before == oldestFirst { matches[0] += 1 }
            if before - after == newestFirst { matches[1] += 1 }
            if before - after == oldestFirst { matches[2] += 1 }
            if after - before == newestFirst { matches[3] += 1 }
        }
        let negative = max(matches[0], matches[1])
        let positive = max(matches[2], matches[3])
        guard negative != positive, max(negative, positive) * 10 >= steps * 8 else { return nil }
        return negative > positive ? .negative : .positive
    }

    /// Bank accounts write money out with a minus. Some credit cards write spending without one.
    private func moneyOut(
        _ amounts: [Decimal?], balanceColumn: Int?, _ doubts: inout Set<StatementDoubt>
    ) -> StatementLayout.MoneyOut {
        if let balanceColumn, let sign = balanceSign(amounts, balance: balanceColumn) { return sign }
        let negative = amounts.count { $0 ?? 0 < 0 }
        let positive = amounts.count { $0 ?? 0 > 0 }
        if negative == 0 { return .positive }
        if negative >= positive { return .negative }
        // More plusses than minuses is either a card, or an account with a lot of money coming in.
        doubts.insert(.moneyOut)
        return negative * 3 <= positive ? .positive : .negative
    }

    /// The column that says "debit" or "credit" on every row.
    private var directionColumn: Int? {
        let width = rows.map(\.count).max() ?? 0
        return (0..<width).first { column in
            rows.allSatisfy { StatementDirection($0.cell(column)) != nil }
        }
    }

    // MARK: - Description

    private func descriptionColumn(excluding used: [Int]) -> Int? {
        let width = rows.map(\.count).max() ?? 0
        let columns = (0..<width).filter { column in
            !used.contains(column) && rows.contains { $0.cell(column).contains(where: \.isLetter) }
                && rows.contains { !$0.cell(column).isEmpty && StatementDate($0.cell(column)) == nil }
        }
        // In order of how clearly the heading names who was paid.
        for word in Self.payeeWords {
            if let column = columns.first(where: {
                heading($0, hasAny: [word]) && !heading($0, hasAny: ["type", "account", "category", "id", "bank", "from"])
            }) { return column }
        }
        // Names vary more than anything else that is written in words.
        return columns.max { variety(of: $0) < variety(of: $1) }
    }

    private static let payeeWords = [
        "merchant", "payee", "counter", "counterparty", "beneficiary", "name",
        "description", "narrative", "narration", "particulars", "memo", "details", "transaction", "reference",
    ]

    private func variety(of column: Int) -> Int {
        Set(rows.map { $0.cell(column) }.filter { $0.contains(where: \.isLetter) }).reduce(0) { $0 + $1.count }
    }

    /// Whether a heading contains one of the words, so "in" doesn't match "beginning".
    private func heading(_ column: Int, hasAny words: [String]) -> Bool {
        headings.cell(column).split { !$0.isLetter }.contains { words.contains(String($0)) }
    }
}
