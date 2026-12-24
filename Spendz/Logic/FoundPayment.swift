import Foundation

/// A repeating payment found in a statement or a screenshot, which the user can correct before it is added.
struct FoundPayment: Identifiable {
    let id = UUID()
    var name: String
    var amount: Decimal
    /// Nil when a screenshot doesn't show it, until the user fills it in.
    var frequency: PaymentFrequency?
    /// A day it leaves the account on. Nil when a screenshot doesn't show one, until the user fills it in.
    var paymentDate: Date?
    var type: PaymentType
    var category: PaymentCategory
    var cancelURL: URL?
    /// How many times it left the account in a statement. Nil when it comes from a screenshot.
    let timesSeen: Int?
    let isAlreadyAdded: Bool
    /// Whether the user wants to add it.
    var isSelected: Bool

    var isComplete: Bool { frequency != nil && paymentDate != nil }

    /// Nil while the frequency or date is missing.
    func makePayment() -> Payment? {
        guard let frequency, let paymentDate else { return nil }
        return Payment(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            amount: amount,
            frequency: frequency,
            paymentDate: paymentDate,
            type: type,
            category: category,
            cancelURL: cancelURL
        )
    }

    /// Whether the user already has it, under the same name, one remembered from a statement, or with the same amount on the same day.
    static func isAdded(
        name: String, amount: Decimal, frequency: PaymentFrequency?, date: Date?,
        bankName: String? = nil, in existing: [Payment], calendar: Calendar
    ) -> Bool {
        existing.contains { payment in
            if AccountName.isSame(payment.name, name) { return true }
            if let bankName, payment.bankName == bankName { return true }
            guard let frequency, let date else { return false }
            return payment.amount == amount && payment.frequency == frequency
                && frequency.usualDay(of: payment.paymentDate, calendar: calendar) == frequency.usualDay(of: date, calendar: calendar)
        }
    }
}

extension PaymentFrequency {
    /// The day of the week or month it leaves on.
    func usualDay(of date: Date, calendar: Calendar) -> Int {
        switch self {
        case .weekly, .fortnightly: calendar.component(.weekday, from: date)
        case .monthly, .quarterly, .yearly: calendar.component(.day, from: date)
        }
    }
}
