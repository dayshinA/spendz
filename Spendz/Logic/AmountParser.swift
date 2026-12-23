import Foundation

enum AmountParser {
    /// Reads a typed amount using the locale's separators. Returns nil unless it is above zero, or zero where allowed.
    static func parse(_ text: String, allowsZero: Bool = false, locale: Locale = .current) -> Decimal? {
        let style = Decimal.FormatStyle(locale: locale)
        guard let amount = try? Decimal(text, format: style), amount > 0 || (allowsZero && amount == 0) else { return nil }
        return amount
    }

    /// Writes an amount as editable text that `parse` reads back unchanged.
    static func text(for amount: Decimal, locale: Locale = .current) -> String {
        let minimumDigits = amount.exponent < 0 ? 2 : 0
        return amount.formatted(
            Decimal.FormatStyle(locale: locale)
                .grouping(.never)
                .precision(.fractionLength(minimumDigits...20))
        )
    }
}
