import Foundation
import SwiftData

/// The person using the app. Created at the end of the first-start setup, so there is none before it.
@Model
final class Profile {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""

    private(set) var countryRaw: String = Country.unitedKingdom.rawValue
    private(set) var currencyRaw: String = Currency.pound.rawValue

    var country: Country {
        get { Country(rawValue: countryRaw) ?? .unitedKingdom }
        set { countryRaw = newValue.rawValue }
    }

    var currency: Currency {
        get { Currency(rawValue: currencyRaw) ?? .pound }
        set { currencyRaw = newValue.rawValue }
    }

    init(name: String, country: Country, currency: Currency) {
        self.name = name
        self.countryRaw = country.rawValue
        self.currencyRaw = currency.rawValue
    }
}
