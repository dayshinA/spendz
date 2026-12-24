import Foundation

/// A bank statement's rows and how to read them. Lives in memory only, and is gone once the import closes.
struct Statement: Identifiable, Hashable {
    let id = UUID()
    /// One line of a statement.
    struct Transaction {
        let date: Date
        let description: String
        /// Above zero when money left the account.
        let amountOut: Decimal
        /// How the bank says it was paid. Nil when it doesn't.
        let type: PaymentType?
    }

    /// Those with a date and an amount, without the headings and account details around them.
    let rows: [[String]]
    let headings: [String]
    var layout: StatementLayout
    /// Every file's own rows, for working out which days the statement covers.
    var files: [[[String]]] = []
    /// What to ask the user before trusting the layout.
    let doubts: Set<StatementDoubt>
    var calendar = Calendar.current

    /// Every row that can be read, oldest first.
    var transactions: [Transaction] {
        rows.compactMap(transaction).sorted { $0.date < $1.date }
    }

    /// The days covered, from the first to the last row of each file. A month left out between two files isn't covered.
    var periods: [ClosedRange<Date>] {
        let ranges = files.compactMap { rows -> ClosedRange<Date>? in
            let dates = rows.compactMap { transaction(from: $0)?.date }
            guard let first = dates.min(), let last = dates.max() else { return nil }
            return first...last
        }
        return ranges.sorted { $0.lowerBound < $1.lowerBound }.reduce(into: []) { periods, range in
            // One month's last payment and the next month's first can be days apart.
            if let last = periods.last,
               let reach = calendar.date(byAdding: .day, value: 7, to: last.upperBound), range.lowerBound <= reach {
                periods[periods.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
            } else {
                periods.append(range)
            }
        }
    }

    /// Nil when the row can't be read, or the payment never went through.
    func transaction(from row: [String]) -> Transaction? {
        guard let date = StatementDate(row.cell(layout.dateColumn))?.date(order: layout.dateOrder, calendar: calendar),
              let amountOut = amountOut(in: row),
              !row.contains(where: { Self.failedStates.contains($0.lowercased()) })
        else { return nil }
        return Transaction(
            date: date,
            description: row.cell(layout.descriptionColumn),
            amountOut: amountOut,
            type: PaymentDescription.type(in: row)
        )
    }

    private func amountOut(in row: [String]) -> Decimal? {
        let amount = StatementAmount.parse(row.cell(layout.amountColumn), decimalSeparator: layout.decimalSeparator)
        if let moneyInColumn = layout.moneyInColumn {
            // Banks fill the unused column with nothing or with zero. Some write money out with a minus as well.
            if let amount, amount != 0 { return abs(amount) }
            return StatementAmount.parse(row.cell(moneyInColumn), decimalSeparator: layout.decimalSeparator).map { -abs($0) }
        }
        guard let amount else { return nil }
        if let directionColumn = layout.directionColumn {
            return StatementDirection(row.cell(directionColumn)).map { $0 == .out ? abs(amount) : -abs(amount) }
        }
        return layout.moneyOut == .negative ? -amount : amount
    }

    // Each file read is its own statement, whatever it contains.
    static func == (one: Statement, other: Statement) -> Bool { one.id == other.id && one.layout == other.layout }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    private static let failedStates: Set = ["reverted", "declined", "failed", "cancelled"]
}

/// Which way the money went, as written in a column of its own.
enum StatementDirection {
    case out, `in`

    init?(_ text: String) {
        switch text.lowercased() {
        case "dr", "d", "debit", "out", "money out", "withdrawal", "sent": self = .out
        case "cr", "c", "credit", "in", "money in", "deposit", "received": self = .in
        default: return nil
        }
    }
}

extension [String] {
    /// The cell in a column, or nothing when the row is too short.
    func cell(_ column: Int) -> String {
        indices.contains(column) ? self[column] : ""
    }
}
