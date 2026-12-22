import SwiftUI

extension EnvironmentValues {
    /// The currency chosen in the profile.
    @Entry var currency = Currency.pound
}

extension FormatStyle where Self == Decimal.FormatStyle.Currency {
    /// Written with the short symbol, such as $ rather than US$, as the app only shows one currency.
    static func money(in currency: Currency, locale: Locale = .current) -> Self {
        .currency(code: currency.rawValue).presentation(.narrow).locale(locale)
    }
}
