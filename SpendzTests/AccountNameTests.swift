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

    @Test func suggestsOnlyBanksNotAddedYet() {
        let all = AccountName.suggestions(existing: [])
        let rest = AccountName.suggestions(existing: ["revolut", "Joint card"])
        #expect(all.contains("Revolut"))
        #expect(rest == all.filter { $0 != "Revolut" })
    }
}
