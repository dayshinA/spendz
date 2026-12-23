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

    @Test func readsZeroOnlyWhereAllowed() {
        #expect(AmountParser.parse("0", allowsZero: true, locale: uk) == 0)
        #expect(AmountParser.parse("-5", allowsZero: true, locale: uk) == nil)
    }

    @Test func writesEditableText() throws {
        let amount = try #require(Decimal(string: "1250.5"))
        #expect(AmountParser.text(for: amount, locale: uk) == "1250.50")
        #expect(AmountParser.text(for: amount, locale: Locale(identifier: "de_DE")) == "1250,50")
        #expect(AmountParser.text(for: 12, locale: uk) == "12")
    }

    @Test(arguments: ["en_GB", "de_DE", "fr_FR", "ar_EG"], ["0.01", "12", "12.99", "1250.5", "9.12345678"])
    func writtenTextReadsBackUnchanged(localeID: String, value: String) throws {
        let locale = Locale(identifier: localeID)
        let amount = try #require(Decimal(string: value))
        let text = AmountParser.text(for: amount, locale: locale)
        #expect(AmountParser.parse(text, locale: locale) == amount)
    }
}
