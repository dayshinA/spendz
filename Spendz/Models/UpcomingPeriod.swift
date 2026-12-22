import Foundation

enum UpcomingPeriod: CaseIterable, Identifiable {
    case week, month

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .week: "This week"
        case .month: "This month"
        }
    }

    var calendarUnit: Calendar.Component {
        switch self {
        case .week: .weekOfYear
        case .month: .month
        }
    }
}
