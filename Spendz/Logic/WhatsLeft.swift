import Foundation

/// What remains of a month's income after recurring costs. Negative when the costs are higher.
struct WhatsLeft {
    let monthly: Decimal

    init(monthlyIncome: Decimal, totals: PaymentTotals) {
        monthly = monthlyIncome - totals.monthlyCost
    }
}
