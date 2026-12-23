import Foundation

/// What remains of a month's income after recurring costs. Negative when the costs are higher.
struct WhatsLeft {
    let monthly: Decimal
    /// How much of the income the costs use, from 0 to 1.
    let committedShare: Double

    init(monthlyIncome: Decimal, totals: PaymentTotals) {
        self.init(monthlyIncome: monthlyIncome, monthlyCost: totals.monthlyCost)
    }

    init(monthlyIncome: Decimal, monthlyCost: Decimal) {
        monthly = monthlyIncome - monthlyCost
        let share = monthlyIncome > 0 ? monthlyCost / monthlyIncome : 1
        committedShare = min(NSDecimalNumber(decimal: share).doubleValue, 1)
    }
}
