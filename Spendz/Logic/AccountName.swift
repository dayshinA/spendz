import Foundation

enum AccountName {
    private static let common = [
        "Barclays", "Revolut", "Monzo", "Lloyds", "HSBC", "NatWest",
        "Santander", "Starling", "Nationwide", "Halifax", "American Express",
    ]

    /// Trims a typed name. Returns nil when it is empty or already used.
    static func clean(_ text: String, existing: [String]) -> String? {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !existing.contains(where: { isSame($0, name) }) else { return nil }
        return name
    }

    /// Common UK banks the user hasn't added yet.
    static func suggestions(existing: [String]) -> [String] {
        common.filter { clean($0, existing: existing) != nil }
    }

    static func isSame(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
}
