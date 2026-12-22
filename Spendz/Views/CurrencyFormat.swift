import Foundation

extension FormatStyle where Self == Decimal.FormatStyle.Currency {
    /// The currency of the user's locale.
    static var userCurrency: Self {
        .currency(code: Locale.current.currency?.identifier ?? "GBP")
    }
}
