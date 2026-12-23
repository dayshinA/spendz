import Foundation

/// The app's main areas, in the order of the tab bar.
enum AppTab: CaseIterable {
    case home, payments, upcoming, insights

    var title: LocalizedStringResource {
        switch self {
        case .home: "Home"
        case .payments: "Payments"
        case .upcoming: "Upcoming"
        case .insights: "Insights"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house.fill"
        case .payments: "creditcard.fill"
        case .upcoming: "calendar"
        case .insights: "chart.bar.fill"
        }
    }

    /// The step of the guided tour that points at the tab itself.
    var tourStep: TourStep? {
        switch self {
        case .home: nil
        case .payments: .payments
        case .upcoming: .upcoming
        case .insights: .insights
        }
    }
}
