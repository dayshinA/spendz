import Foundation
import SwiftData

/// A price a payment used to have, and when it stopped applying.
@Model
final class PriceChange {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var oldAmount: Decimal = Decimal.zero
    var changedAt: Date = Date.now
    var payment: Payment? = nil

    /// Kept with the amount, as 10 a month and 10 a year are different prices.
    private(set) var oldFrequencyRaw: String = PaymentFrequency.monthly.rawValue

    var oldFrequency: PaymentFrequency {
        get { PaymentFrequency(rawValue: oldFrequencyRaw) ?? .monthly }
        set { oldFrequencyRaw = newValue.rawValue }
    }

    init(oldAmount: Decimal, oldFrequency: PaymentFrequency, changedAt: Date) {
        self.oldAmount = oldAmount
        self.oldFrequencyRaw = oldFrequency.rawValue
        self.changedAt = changedAt
    }
}
