import Foundation

/// What an account is for. A card has no balance in Spendz, because it is money owed.
enum AccountKind: String, CaseIterable, Identifiable {
    case current, savings, card

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .current: "Current account"
        case .savings: "Savings account"
        case .card: "Credit card"
        }
    }
}
