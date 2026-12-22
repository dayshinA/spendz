import Foundation
import SwiftData

/// Something the user is saving for. Spendz records the money saved but never moves any.
@Model
final class SavingsGoal {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""
    var target: Decimal = Decimal.zero
    /// Set through `plan`, which keeps only one of the two.
    private(set) var targetDate: Date? = nil
    private(set) var monthlyAmount: Decimal? = nil
    /// The payment that already puts money aside for this goal, such as a standing order into savings.
    var fundedBy: Payment? = nil
    @Relationship(deleteRule: .cascade, inverse: \SavingsEntry.goal)
    private(set) var entries: [SavingsEntry] = []

    var plan: SavingsPlan {
        get {
            if let monthlyAmount { .monthly(monthlyAmount) } else { .by(targetDate ?? .now) }
        }
        set {
            switch newValue {
            case .by(let date): (targetDate, monthlyAmount) = (date, nil)
            case .monthly(let amount): (targetDate, monthlyAmount) = (nil, amount)
            }
        }
    }

    var saved: Decimal { entries.reduce(0) { $0 + $1.amount } }

    /// Newest first. SwiftData doesn't keep a relationship in order.
    var history: [SavingsEntry] {
        entries.sorted { $0.date > $1.date }
    }

    init(name: String, target: Decimal, plan: SavingsPlan) {
        self.name = name
        self.target = target
        self.plan = plan
    }

    /// Records money put in, or taken out when the amount is negative.
    func log(_ amount: Decimal, on date: Date = .now) {
        entries.append(SavingsEntry(amount: amount, date: date))
    }
}
