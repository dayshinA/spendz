import Foundation
import SwiftData

/// Money the user has put towards a goal, or taken back out of it.
@Model
final class SavingsEntry {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    /// Negative when the money was taken out.
    var amount: Decimal = Decimal.zero
    var date: Date = Date.now
    var goal: SavingsGoal? = nil

    init(amount: Decimal, date: Date) {
        self.amount = amount
        self.date = date
    }
}
