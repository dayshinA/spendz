import Foundation

/// What remains of a month's income after recurring costs. Negative when the costs are higher.
struct WhatsLeft {
    let monthly: Decimal
    /// How much of the income the costs use, from 0 to 1.
    let committedShare: Double

    init(monthlyIncome: Decimal, totals: PaymentTotals) {
        monthly = monthlyIncome - totals.monthlyCost
        let share = monthlyIncome > 0 ? totals.monthlyCost / monthlyIncome : 1
        committedShare = min(NSDecimalNumber(decimal: share).doubleValue, 1)
    }
}
