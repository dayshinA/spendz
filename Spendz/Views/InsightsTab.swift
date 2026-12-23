import Foundation

/// The parts of the Insights screen, in the order of its switcher.
enum InsightsTab: CaseIterable, Identifiable {
    case spending, income, savings

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .spending: "Spending"
        case .income: "Income"
        case .savings: "Savings"
        }
    }
}
