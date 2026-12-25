import Foundation

/// Where the user lives. Decides which banks are suggested, and how unclear dates in an import are read.
enum Country: String, CaseIterable, Identifiable {
    case unitedKingdom = "GB", ghana = "GH", unitedStates = "US"

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .unitedKingdom: "United Kingdom"
        case .ghana: "Ghana"
        case .unitedStates: "United States"
        }
    }

    var flag: String {
        switch self {
        case .unitedKingdom: "🇬🇧"
        case .ghana: "🇬🇭"
        case .unitedStates: "🇺🇸"
        }
    }

    /// The phone's region, or the UK when the app doesn't offer it.
    static func suggested(for locale: Locale = .current) -> Country {
        locale.region.flatMap { Country(rawValue: $0.identifier) } ?? .unitedKingdom
    }
}
