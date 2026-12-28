import Foundation
import SwiftData

/// The person using the app. Created at the end of the first-start setup, so there is none before it.
@Model
final class Profile {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""
    /// True until the guided tour is finished or skipped. False for profiles made before there was a tour.
    var needsTour: Bool = false
    /// The screens already explained, as `ScreenGuide` raw values.
    var seenGuides: [String] = []
    /// A month's food, travel and going out. Nil until the user sets it.
    var everydaySpending: Decimal? = nil
    /// The account it leaves from. Nil until the user picks one.
    var everydaySpendingFrom: Account? = nil

    /// Whether to notify the user when it's worth checking their balances. Off until they turn it on.
    var hasBalanceNudges: Bool = false
    /// Whether those notifications show amounts, which anyone can see on a lock screen.
    var nudgesShowAmounts: Bool = false
    /// When the last ones were sent and the next ones will be, to keep to the weekly limit.
    var nudgeDates: [Date] = []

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
        self.needsTour = true
        self.countryRaw = country.rawValue
        self.currencyRaw = currency.rawValue
    }
}
