import Foundation

/// What amounts are shown in, whatever the country. The raw value is the ISO code.
enum Currency: String, CaseIterable, Identifiable {
    case pound = "GBP", cedi = "GHS", dollar = "USD"

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .pound: "British pound (£)"
        case .cedi: "Ghanaian cedi (GH₵)"
        case .dollar: "US dollar ($)"
        }
    }

    /// The phone's currency, or pounds when the app doesn't offer it.
    static func suggested(for locale: Locale = .current) -> Currency {
        locale.currency.flatMap { Currency(rawValue: $0.identifier) } ?? .pound
    }
}
