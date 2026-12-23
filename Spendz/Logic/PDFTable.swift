import CoreGraphics
import Foundation

/// Rebuilds a statement's table from where the words sit on each page, as a PDF has no rows or columns of its own.
/// The result has the same shape as a CSV file, so `StatementFinder` reads both.
struct PDFTable {
    /// One table for each document. They share their columns and start with the same headings.
    let tables: [[[String]]]
    /// Whether the documents' headings differ, so they come from different kinds of account.
    let hasDifferentLayouts: Bool

    init(documents: [[[StatementWord]]], country: Country, calendar: Calendar = .current, today: Date = .now) {
        let documents = documents.map { pages in pages.map { Self.lines(on: $0) } }
        let columns = Self.columns(in: documents.flatMap { pages in
            // Where only the last line of a payment has its amount, the lines with a date have none.
            Self.amountIsOnLastLine(pages) ? pages.joined().filter { !Self.isSummary($0.text) } : pages.joined().filter { $0.date != nil }
        })
        let found = documents.map { document in
            document.lazy.joined().compactMap { Self.headings(in: $0, columns: columns) }
                .max { Self.count($0) < Self.count($1) } ?? []
        }
        let named = found.map { Set($0.filter { !$0.isEmpty }) }
        hasDifferentLayouts = named.contains { one in
            named.contains { !one.isSubset(of: $0) && !$0.isSubset(of: one) }
        }

        let entries = documents.map { Self.entries(in: $0, columns: columns) }
        // A direction is only useful when every payment sits under a heading that gives one.
        let hasDirections = entries.joined().allSatisfy { $0.direction != nil }
        let headings = ["date", "description"]
            + (found.max { Self.count($0) < Self.count($1) } ?? []).padded(to: columns.count)
        tables = zip(documents, entries).map { document, entries in
            let years = YearFinder(lines: Array(document.joined()), country: country, calendar: calendar, today: today)
            return [headings] + entries.map { entry in
                [years.fullDate(entry.date), entry.text] + entry.amounts + (hasDirections ? [entry.direction ?? ""] : [])
            }
        }
    }

    private static func count(_ headings: [String]) -> Int { headings.count { !$0.isEmpty } }

    // MARK: - Lines

    /// Groups a page's words into lines, from top to bottom.
    private static func lines(on page: [StatementWord]) -> [PDFLine] {
        var lines: [[StatementWord]] = []
        for word in page.sorted(by: { $0.frame.midY > $1.frame.midY }) {
            if let last = lines.last?.first, abs(last.frame.midY - word.frame.midY) < last.frame.height / 2 {
                lines[lines.count - 1].append(word)
            } else {
                lines.append([word])
            }
        }
        return lines.map { PDFLine(words: $0.sorted { $0.frame.minX < $1.frame.minX }) }
    }

    // MARK: - Columns

    /// Where the amounts line up.
    private static func columns(in lines: [PDFLine]) -> [ClosedRange<CGFloat>] {
        var columns: [ClosedRange<CGFloat>] = []
        let ranges = lines.flatMap { $0.amounts.map(\.range) }
        for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = columns.last, last.overlaps(range) {
                columns[columns.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
            } else {
                columns.append(range)
            }
        }
        return columns
    }

    /// The heading over each column, or nil when the line isn't the table's heading.
    private static func headings(in line: PDFLine, columns: [ClosedRange<CGFloat>]) -> [String]? {
        guard line.amounts.isEmpty else { return nil }
        let cells = line.cells.filter { cell in cell.words.contains { headingWords.contains($0) } }
        let headings = columns.map { column in
            // A heading can start left of a narrow column, so the nearest one counts.
            let nearest = cells.min { $0.distance(to: column) < $1.distance(to: column) }
            return nearest.flatMap { $0.distance(to: column) < 30 ? $0.words.joined(separator: " ") : nil } ?? ""
        }
        let isTable = line.cells.contains { $0.words.contains("date") || $0.words.contains("description") }
        let found = count(headings)
        return found >= 2 || (found == 1 && isTable) ? headings : nil
    }

    private static let headingWords: Set = [
        "amount", "value", "debit", "debits", "credit", "credits", "out", "in", "withdrawal", "withdrawals", "withdrawn",
        "deposit", "deposits", "payments", "receipts", "balance",
    ]

    // MARK: - Entries

    private struct Entry {
        let date: String
        var text: String
        let amounts: [String]
        let direction: String?
    }

    private static func entries(in pages: [[PDFLine]], columns: [ClosedRange<CGFloat>]) -> [Entry] {
        var entries: [Entry] = []
        var date: String?
        var direction: String?
        let amountIsLast = amountIsOnLastLine(pages)

        for page in pages {
            // Lines waiting for the one with their amount.
            var pending: [String] = []
            var previous: PDFLine?
            for line in page {
                defer { previous = line }
                let isNextLine = previous.map { $0.y - line.y < line.height * 2 } ?? false
                // Banks print the date once for all of a day's payments.
                if let newDate = line.date {
                    date = newDate
                    pending = []
                }
                let amounts = columns.map { column in line.amounts.first { $0.range.overlaps(column) }?.text ?? "" }
                if amounts.contains(where: { !$0.isEmpty }) {
                    let text = (pending + [line.text]).filter { !$0.isEmpty }.joined(separator: " ")
                    pending = []
                    guard let date, !text.isEmpty, !isSummary(text) else { continue }
                    entries.append(Entry(date: date, text: text, amounts: amounts, direction: direction))
                } else if headings(in: line, columns: columns) != nil {
                    pending = []
                } else if line.date == nil, let section = section(line) {
                    direction = section
                    pending = []
                } else if amountIsLast {
                    if !isNextLine && line.date == nil { pending = [] }
                    if date != nil { pending = pending.suffix(2) + [line.text] }
                } else if isNextLine, line.date == nil, previous?.amounts.isEmpty == false, let last = entries.last,
                          PaymentDescription(last.text).isOnlyBankWords {
                    // "DIRECT DEBIT" with the company's name on the line below.
                    entries[entries.count - 1].text += " " + line.text
                }
            }
        }
        return entries
    }

    /// Some banks put the amount beside the first line of a payment, and others beside the last.
    private static func amountIsOnLastLine(_ pages: [[PDFLine]]) -> Bool {
        let dated = pages.joined().count { $0.date != nil }
        let late = pages.reduce(0) { count, page in
            count + zip(page, page.dropFirst()).count { line, next in
                line.date != nil && line.amounts.isEmpty && next.date == nil && !next.amounts.isEmpty
                    && line.y - next.y < line.height * 2
            }
        }
        return late > 0 && late * 4 >= dated
    }

    private static func isSummary(_ text: String) -> Bool {
        text.uppercased().contains(
            /^(TOTAL|BALANCE|(YOUR |OPENING |CLOSING |START(ING)? |END(ING)? |BEGINNING |PREVIOUS |NEW )+BALANCE|BROUGHT FORWARD|CARRIED FORWARD)\b/
        )
    }

    /// Statements with one unsigned amount column put money in and money out under separate titles.
    private static func section(_ line: PDFLine) -> String? {
        let words = Set(line.cells.flatMap(\.words))
        guard line.words.count <= 6 else { return nil }
        let isIn = !words.isDisjoint(with: ["deposits", "additions", "credits"])
        let isOut = !words.isDisjoint(with: ["withdrawals", "purchases", "debits", "checks", "fees"])
        if isIn && isOut { return nil }
        if isIn { return "in" }
        return isOut || words.contains("payments") ? "out" : nil
    }
}

/// A line of a PDF page, split into its date, its words and the amounts at its end.
private struct PDFLine {
    struct Amount {
        let text: String
        let range: ClosedRange<CGFloat>
    }

    /// Words close enough together to be one heading.
    struct Cell {
        let words: [String]
        let range: ClosedRange<CGFloat>

        func distance(to column: ClosedRange<CGFloat>) -> CGFloat {
            max(0, column.lowerBound - range.upperBound, range.lowerBound - column.upperBound)
        }
    }

    let words: [StatementWord]
    /// As written, so often with no year.
    let date: String?
    let text: String
    let amounts: [Amount]
    let y: CGFloat
    let height: CGFloat

    init(words: [StatementWord]) {
        self.words = words
        y = words.first?.frame.midY ?? 0
        height = words.map(\.frame.height).max() ?? 0

        var rest = words[...]
        var date: String?
        if let found = Self.date(in: rest, spacing: height) {
            date = found.text
            rest = rest.dropFirst(found.count)
            // The day it was made is often followed by the day it reached the account.
            if let second = Self.date(in: rest, spacing: height) { rest = rest.dropFirst(second.count) }
        }
        self.date = date

        var amounts: [Amount] = []
        var remaining = rest
        var mark = ""
        var markX: CGFloat = 0
        while let word = remaining.last {
            if Self.isMoney(word.text) {
                let isMarked = !mark.isEmpty && markX - word.frame.maxX < height
                amounts.insert(
                    Amount(text: word.text + (isMarked ? mark : ""), range: word.frame.minX...word.frame.maxX), at: 0
                )
                mark = ""
            } else if Self.marks.contains(word.text.uppercased()) {
                // CR, DR and a minus change the amount before them. The others only describe the balance.
                mark = ["CR", "DR", "-"].contains(word.text.uppercased()) ? word.text : ""
                markX = word.frame.minX
            } else if amounts.isEmpty || !Self.isCurrency(word.text) {
                break
            }
            remaining = remaining.dropLast()
        }
        self.amounts = amounts
        text = (amounts.isEmpty ? rest : remaining).map(\.text).joined(separator: " ")
    }

    var cells: [Cell] {
        var groups: [[StatementWord]] = []
        for word in words {
            if let last = groups.last?.last, word.frame.minX - last.frame.maxX < height * 0.7 {
                groups[groups.count - 1].append(word)
            } else {
                groups.append([word])
            }
        }
        return groups.map { group in
            Cell(
                words: group.flatMap { $0.text.lowercased().split { !$0.isLetter }.map(String.init) },
                range: group[0].frame.minX...max(group[0].frame.minX, group[group.count - 1].frame.maxX)
            )
        }
    }

    private static let marks: Set = ["CR", "DR", "-", "D", "C", "OD"]

    /// Money is printed with its pence, unlike most reference numbers.
    private static func isMoney(_ text: String) -> Bool {
        text.contains(/[.,]\d{2}(\D|$)/)
            && (StatementAmount.parse(text, decimalSeparator: ".") ?? StatementAmount.parse(text, decimalSeparator: ",")) != nil
    }

    private static func isCurrency(_ text: String) -> Bool {
        !text.contains(where: \.isNumber) && StatementAmount.parse("1 \(text)", decimalSeparator: ".") != nil
    }

    /// A date in the first words, which stops at a gap wide enough to be the next column.
    private static func date(in words: ArraySlice<StatementWord>, spacing: CGFloat) -> (text: String, count: Int)? {
        var joined: [String] = []
        var short: (String, Int)?
        for (index, word) in words.prefix(3).enumerated() {
            if index > 0, word.frame.minX - words[words.startIndex + index - 1].frame.maxX > spacing * 0.7 { break }
            joined.append(word.text)
            let text = joined.joined(separator: " ")
            if StatementDate(text) != nil { return (text, index + 1) }
            if short == nil, YearFinder.isShortDate(text) { short = (text, index + 1) }
        }
        return short
    }
}

/// Adds the year to dates such as "03 Feb", from the full dates printed elsewhere in the statement.
private struct YearFinder {
    private let lastDay: Date
    private let order: DateOrder
    private let calendar: Calendar

    init(lines: [PDFLine], country: Country, calendar: Calendar, today: Date) {
        let usual: DateOrder = country == .unitedStates ? .monthFirst : .dayFirst
        let other: DateOrder = usual == .dayFirst ? .monthFirst : .dayFirst
        let short = lines.compactMap(\.date).filter { Self.isShortDate($0) }
        let isPossible = short.allSatisfy { StatementDate("\($0) 2024")?.date(order: usual, calendar: calendar) != nil }
        order = isPossible ? usual : other
        self.calendar = calendar

        // A card's payment can be due a few weeks after the statement. Anything later isn't about this one.
        let limit = calendar.date(byAdding: .day, value: 31, to: today) ?? today
        let dates = lines.flatMap { line in
            line.words.indices.compactMap { index in
                (1...3).lazy.compactMap { count in
                    StatementDate(line.words[index...].prefix(count).map(\.text).joined(separator: " "))
                }.first?.date(order: isPossible ? usual : other, calendar: calendar)
            }
        }
        lastDay = dates.filter { $0 <= limit }.max() ?? today
    }

    /// The latest year that doesn't put the date after the statement.
    func fullDate(_ text: String) -> String {
        guard StatementDate(text) == nil else { return text }
        let year = calendar.component(.year, from: lastDay)
        let match = (0...4).lazy.map { "\(text) \(year - $0)" }.first {
            StatementDate($0)?.date(order: order, calendar: calendar).map { $0 <= lastDay } ?? false
        }
        return match ?? text
    }

    /// Whether only the year is missing.
    static func isShortDate(_ text: String) -> Bool {
        guard text.contains(where: { $0.isLetter || $0 == "/" || $0 == "-" }), StatementDate(text) == nil,
              // A leap year, so that 29 February counts.
              let date = StatementDate("\(text) 2024") else { return false }
        let calendar = Calendar(identifier: .gregorian)
        return DateOrder.allCases.contains { date.date(order: $0, calendar: calendar) != nil }
    }
}

private extension [String] {
    func padded(to count: Int) -> [String] {
        self + Array(repeating: "", count: Swift.max(0, count - self.count))
    }
}
