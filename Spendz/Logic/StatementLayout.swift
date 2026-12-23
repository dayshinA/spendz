import Foundation

/// Which column of a statement holds what, and how its dates and amounts are written.
struct StatementLayout: Equatable {
    /// How a single amount column shows that money left the account.
    enum MoneyOut: CaseIterable, Identifiable {
        case negative, positive

        var id: Self { self }
    }

    var dateColumn: Int
    var descriptionColumn: Int
    /// The only amount column, or the money out one when there is also a column for money in.
    var amountColumn: Int
    var moneyInColumn: Int?
    /// A column that says "debit" or "credit" beside an amount with no sign.
    var directionColumn: Int?
    var moneyOut = MoneyOut.negative
    var dateOrder = DateOrder.dayFirst
    var decimalSeparator: Character = "."
}

/// Something the file doesn't settle, so the user is asked.
enum StatementDoubt: Hashable {
    case dateOrder, columns, moneyOut
}
