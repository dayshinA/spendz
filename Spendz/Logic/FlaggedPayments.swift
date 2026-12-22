import Foundation

/// The payments marked "cancel soon" or "free trial", and what cutting them all would save.
struct FlaggedPayments {
    let payments: [Payment]
    let saving: PaymentTotals
    /// What cancelling frees up each month for savings. Payments that fund a goal are left out, as they already do.
    let monthlyForGoals: Decimal

    init(payments: [Payment]) {
        self.payments = payments.filter(\.isFlagged)
        saving = PaymentTotals(payments: self.payments)
        monthlyForGoals = PaymentTotals(payments: self.payments.filter(\.fundedGoals.isEmpty)).monthlyCost
    }
}
