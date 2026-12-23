import Foundation

/// A repeating payment found in a statement, which the user can correct before it is added.
struct FoundPayment: Identifiable {
    let id = UUID()
    var name: String
    var amount: Decimal
    var frequency: PaymentFrequency
    /// The latest day it left the account on its usual day.
    var paymentDate: Date
    var type: PaymentType
    var category: PaymentCategory
    var cancelURL: URL?
    let timesSeen: Int
    let isAlreadyAdded: Bool
    /// Whether the user wants to add it.
    var isSelected: Bool

    func makePayment() -> Payment {
        Payment(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            amount: amount,
            frequency: frequency,
            paymentDate: paymentDate,
            type: type,
            category: category,
            cancelURL: cancelURL
        )
    }
}
