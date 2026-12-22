import Foundation
import Testing
@testable import Spendz

struct CurrencyTests {
    @Test(arguments: zip(Currency.allCases, ["£1,234.50", "GH₵1,234.50", "$1,234.50"]))
    func writesAmountsWithTheShortSymbol(currency: Currency, expected: String) {
        let amount = Decimal(string: "1234.5")!
        #expect(amount.formatted(.money(in: currency, locale: Locale(identifier: "en_GB"))) == expected)
    }

    @Test func suggestsThePhonesCountryAndCurrency() {
        let ghana = Locale(identifier: "en_GH")
        #expect(Country.suggested(for: ghana) == .ghana)
        #expect(Currency.suggested(for: ghana) == .cedi)
    }

    @Test func suggestsTheUKForOtherPlaces() {
        let france = Locale(identifier: "fr_FR")
        #expect(Country.suggested(for: france) == .unitedKingdom)
        #expect(Currency.suggested(for: france) == .pound)
    }
}
