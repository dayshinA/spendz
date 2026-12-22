import Testing
@testable import Spendz

struct AccountNameTests {
    @Test func trimsSpaces() {
        #expect(AccountName.clean("  Joint card ", existing: ["Barclays"]) == "Joint card")
    }

    @Test(arguments: ["", "   ", "barclays", " Barclays "])
    func rejectsEmptyAndUsedNames(text: String) {
        #expect(AccountName.clean(text, existing: ["Barclays"]) == nil)
    }

    @Test(arguments: Country.allCases)
    func suggestsOnlyBanksNotAddedYet(country: Country) throws {
        let all = AccountName.suggestions(for: country, existing: [])
        let added = try #require(all.first)
        let rest = AccountName.suggestions(for: country, existing: [added.lowercased(), "Joint card"])
        #expect(rest == Array(all.dropFirst()))
    }

    @Test func suggestsBanksFromTheChosenCountry() {
        #expect(AccountName.suggestions(for: .ghana, existing: []).contains("GCB Bank"))
        #expect(!AccountName.suggestions(for: .ghana, existing: []).contains("Barclays"))
    }
}
