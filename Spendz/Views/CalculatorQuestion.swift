import Foundation

/// What the calculator can answer, in the order of its switcher.
enum CalculatorQuestion: CaseIterable, Identifiable {
    case afford, save, pay

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .afford: "Afford"
        case .save: "Save up"
        case .pay: "New pay"
        }
    }
}
