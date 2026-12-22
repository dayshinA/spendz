import Foundation

enum PaymentFrequency: String, CaseIterable, Identifiable {
    case weekly, fortnightly, monthly, quarterly, yearly

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .weekly: "Weekly"
        case .fortnightly: "Fortnightly"
        case .monthly: "Monthly"
        case .quarterly: "Quarterly"
        case .yearly: "Yearly"
        }
    }
}
