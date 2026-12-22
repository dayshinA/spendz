import Foundation

/// The active payments marked "cancel soon" or "free trial", and what cutting them all would save.
struct FlaggedPayments {
    let payments: [Payment]
    let saving: PaymentTotals
    /// What cancelling frees up each month for savings. Payments that fund a goal are left out, as they already do.
    let monthlyForGoals: Decimal

    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        self.payments = payments.active(on: now, calendar: calendar).filter(\.isFlagged)
        saving = PaymentTotals(payments: self.payments, on: now, calendar: calendar)
        monthlyForGoals = PaymentTotals(
            payments: self.payments.filter(\.fundedGoals.isEmpty), on: now, calendar: calendar
        ).monthlyCost
    }
}
