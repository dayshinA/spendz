import Foundation

enum PaymentType: String, CaseIterable, Identifiable {
    case subscription, directDebit, standingOrder, bill

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .subscription: "Subscription"
        case .directDebit: "Direct debit"
        case .standingOrder: "Standing order"
        case .bill: "Bill"
        }
    }
}
