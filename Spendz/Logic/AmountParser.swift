import Foundation

enum AmountParser {
    /// Reads a typed amount using the locale's separators. Returns nil unless it is above zero.
    static func parse(_ text: String, locale: Locale = .current) -> Decimal? {
        let style = Decimal.FormatStyle(locale: locale)
        guard let amount = try? Decimal(text, format: style), amount > 0 else { return nil }
        return amount
    }
}
