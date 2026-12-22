import Foundation
import SwiftData

/// What the user earns each month. The app keeps at most one.
@Model
final class Income {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var monthlyAmount: Decimal = Decimal.zero
    /// The day of the month the income arrives, from 1 to 31. Nil until the user sets it.
    var paydayOfMonth: Int? = nil
    /// A month's food, travel and going out. Nil until the user sets it.
    var everydaySpending: Decimal? = nil

    init(monthlyAmount: Decimal, paydayOfMonth: Int? = nil, everydaySpending: Decimal? = nil) {
        self.monthlyAmount = monthlyAmount
        self.paydayOfMonth = paydayOfMonth
        self.everydaySpending = everydaySpending
    }
}
