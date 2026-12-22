import Foundation
import Testing
@testable import Spendz

@MainActor
struct AmountParserTests {
    private let uk = Locale(identifier: "en_GB")

    @Test func readsUKAmounts() {
        #expect(AmountParser.parse("12.99", locale: uk) == Decimal(string: "12.99"))
        #expect(AmountParser.parse("1,250", locale: uk) == 1250)
    }

    @Test func readsCommaDecimals() {
        let germany = Locale(identifier: "de_DE")
        #expect(AmountParser.parse("12,99", locale: germany) == Decimal(string: "12.99"))
    }

    @Test(arguments: ["", " ", "abc", "0", "-5"])
    func rejectsInvalidAmounts(text: String) {
        #expect(AmountParser.parse(text, locale: uk) == nil)
    }
}
