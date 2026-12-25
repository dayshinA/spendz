import Foundation

enum PaymentFrequency: String, CaseIterable, Identifiable {
    case weekly, fortnightly, monthly, quarterly, yearly

    var id: Self { self }

    /// Whether it repeats on a day of the week, not a day of the month.
    var isInWeeks: Bool { self == .weekly || self == .fortnightly }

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
