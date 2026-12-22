import Foundation

enum PaymentCategory: String, CaseIterable, Identifiable {
    case housing, utilities, phoneAndInternet, insurance, transport
    case entertainment, health, finance, giving, other

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .housing: "Housing"
        case .utilities: "Utilities"
        case .phoneAndInternet: "Phone & internet"
        case .insurance: "Insurance"
        case .transport: "Transport"
        case .entertainment: "Entertainment"
        case .health: "Health & fitness"
        case .finance: "Loans & savings"
        case .giving: "Giving"
        case .other: "Other"
        }
    }
}
