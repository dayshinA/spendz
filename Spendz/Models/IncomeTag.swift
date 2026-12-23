import Foundation

/// Where an income comes from.
enum IncomeTag: String, CaseIterable, Identifiable {
    case work, sideJob, family, benefits, gift, other

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .work: "Work"
        case .sideJob: "Side job"
        case .family: "Family"
        case .benefits: "Benefits"
        case .gift: "Gift"
        case .other: "Other"
        }
    }
}
