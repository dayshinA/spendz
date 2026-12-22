import Foundation
import SwiftData

/// A recurring outgoing the user has typed in.
@Model
final class Payment {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""
    var amount: Decimal = Decimal.zero
    var paymentDate: Date = Date.now
    var account: String = ""
    var notes: String = ""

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

    init(
        name: String,
        amount: Decimal,
        frequency: PaymentFrequency,
        paymentDate: Date,
        type: PaymentType,
        category: PaymentCategory,
        account: String = "",
        notes: String = ""
    ) {
        self.name = name
        self.amount = amount
        self.paymentDate = paymentDate
        self.account = account
        self.notes = notes
        self.frequencyRaw = frequency.rawValue
        self.typeRaw = type.rawValue
        self.categoryRaw = category.rawValue
    }
}
