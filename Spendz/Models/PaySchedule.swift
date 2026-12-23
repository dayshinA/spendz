import Foundation

/// How often the user is paid.
enum PaySchedule: String, CaseIterable, Identifiable {
    case weekly, fortnightly, fourWeekly, monthly

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .weekly: "Weekly"
        case .fortnightly: "Fortnightly"
        case .fourWeekly: "Every 4 weeks"
        case .monthly: "Monthly"
        }
    }
}
