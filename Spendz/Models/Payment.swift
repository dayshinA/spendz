import Foundation
import SwiftData

/// A recurring outgoing the user has typed in.
@Model
final class Payment {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""
    /// Set through `changePrice`, so an old price is never lost.
    private(set) var amount: Decimal = Decimal.zero
    /// The user's part of a payment they split with someone. Nil when they pay all of it.
    var ownShare: Decimal? = nil
    var paymentDate: Date = Date.now
    /// The account it leaves from. Nil until the user picks one.
    var paidFrom: Account? = nil
    /// The account's name as typed before accounts existed. `SpendzStore` empties it.
    @Attribute(originalName: "account") var typedAccount: String = ""
    /// The company as the bank writes it, in the form `PaymentDescription.key` gives. Nil until the user matches one.
    var bankName: String? = nil
    var notes: String = ""
    /// A flag for a payment the user means to cancel.
    var isCancelSoon: Bool = false
    /// The day a free trial ends. Nil when the payment isn't a trial.
    var trialEndDate: Date? = nil
    /// The day the user cancelled it. Nil while they still have it.
    var cancelledAt: Date? = nil
    /// The last day of a contract or finance plan. Nil when it carries on until cancelled.
    var endDate: Date? = nil
    /// The company's page for cancelling, typed in by the user.
    var cancelURL: URL? = nil
    /// Whether to notify the user before each payment, and before a trial or the payment itself ends.
    var hasReminder: Bool = false
    @Relationship(deleteRule: .cascade, inverse: \PriceChange.payment)
    private(set) var priceChanges: [PriceChange] = []
    /// Deleting a payment keeps the goals it funds.
    @Relationship(deleteRule: .nullify, inverse: \SavingsGoal.fundedBy)
    private(set) var fundedGoals: [SavingsGoal] = []

    private(set) var frequencyRaw: String = PaymentFrequency.monthly.rawValue
    private(set) var typeRaw: String = PaymentType.subscription.rawValue
    private(set) var categoryRaw: String = PaymentCategory.other.rawValue

    var frequency: PaymentFrequency {
        get { PaymentFrequency(rawValue: frequencyRaw) ?? .monthly }
        set { frequencyRaw = newValue.rawValue }
    }

    var type: PaymentType {
        get { PaymentType(rawValue: typeRaw) ?? .subscription }
        set { typeRaw = newValue.rawValue }
    }

    var category: PaymentCategory {
        get { PaymentCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    /// What it costs the user each time, which is what every total counts.
    var ownCost: Decimal { ownShare ?? amount }

    var isFlagged: Bool { isCancelSoon || trialEndDate != nil }

    /// The old prices, newest first. SwiftData doesn't keep a relationship in order.
    var priceHistory: [PriceChange] {
        priceChanges.sorted { $0.changedAt > $1.changedAt }
    }

    init(
        name: String,
        amount: Decimal,
        ownShare: Decimal? = nil,
        frequency: PaymentFrequency,
        paymentDate: Date,
        type: PaymentType,
        category: PaymentCategory,
        notes: String = "",
        isCancelSoon: Bool = false,
        trialEndDate: Date? = nil,
        endDate: Date? = nil,
        cancelURL: URL? = nil,
        hasReminder: Bool = false
    ) {
        self.name = name
        self.amount = amount
        self.ownShare = ownShare
        self.paymentDate = paymentDate
        self.notes = notes
        self.isCancelSoon = isCancelSoon
        self.trialEndDate = trialEndDate
        self.endDate = endDate
        self.cancelURL = cancelURL
        self.hasReminder = hasReminder
        self.frequencyRaw = frequency.rawValue
        self.typeRaw = type.rawValue
        self.categoryRaw = category.rawValue
    }

    /// Sets the amount and frequency, and keeps the old price if the amount is different.
    func changePrice(to newAmount: Decimal, frequency newFrequency: PaymentFrequency, on date: Date = .now) {
        if newAmount != amount {
            priceChanges.append(PriceChange(oldAmount: amount, oldFrequency: frequency, changedAt: date))
        }
        amount = newAmount
        frequency = newFrequency
    }
}
