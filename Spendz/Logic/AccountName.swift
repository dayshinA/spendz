import Foundation

enum AccountName {
    /// Trims a typed name. Returns nil when it is empty or already used.
    static func clean(_ text: String, existing: [String]) -> String? {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !existing.contains(where: { isSame($0, name) }) else { return nil }
        return name
    }

    /// The country's common banks that the user hasn't added yet.
    static func suggestions(for country: Country, existing: [String]) -> [String] {
        country.commonBanks.filter { clean($0, existing: existing) != nil }
    }

    static func isSame(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
}

private extension Country {
    var commonBanks: [String] {
        switch self {
        case .unitedKingdom: [
            "Barclays", "Revolut", "Monzo", "Lloyds", "HSBC", "NatWest",
            "Santander", "Starling", "Nationwide", "Halifax", "American Express",
        ]
        case .ghana: [
            "GCB Bank", "Ecobank", "Absa", "Stanbic Bank", "Fidelity Bank", "CalBank",
            "Access Bank", "Zenith Bank", "MTN MoMo", "Telecel Cash",
        ]
        case .unitedStates: [
            "Chase", "Bank of America", "Wells Fargo", "Citi", "Capital One",
            "U.S. Bank", "PNC", "American Express", "Discover", "Chime",
        ]
        }
    }
}
