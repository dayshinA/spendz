import Foundation

/// The payments marked "cancel soon" or "free trial", and what cutting them all would save.
struct FlaggedPayments {
    let payments: [Payment]
    let saving: PaymentTotals

    init(payments: [Payment]) {
        self.payments = payments.filter(\.isFlagged)
        saving = PaymentTotals(payments: self.payments)
    }
}
