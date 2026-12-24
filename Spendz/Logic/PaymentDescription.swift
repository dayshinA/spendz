import Foundation

/// Reads who was paid out of a statement's description, such as "DD NETFLIX.COM 8665797172".
struct PaymentDescription {
    /// The words that stay the same from one payment to the next, without references and bank wording.
    let words: [String]
    /// Whether nothing in it says who was paid, such as "DIRECT DEBIT 12345".
    let isOnlyBankWords: Bool

    init(_ text: String) {
        let all = Self.words(in: text)
        let named = all.filter { !Self.bankWords.contains($0) && !Self.isReference($0) }
        isOnlyBankWords = named.isEmpty
        words = named.isEmpty ? all : named
    }

    /// The same for every payment to one company.
    var key: String { words.joined(separator: " ") }

    /// The words as a name. Short ones are usually initials, such as BT.
    var name: String {
        words.map { $0.count <= 2 ? $0 : $0.capitalized }.joined(separator: " ")
    }

    /// The name to show for the company, using the built-in payment's when it is for one.
    var companyName: String {
        // One with no cancel link is a kind of payment, such as Water, so the company's own name says more.
        guard let commonPayment, commonPayment.cancelURL != nil else { return name }
        return commonPayment.name
    }

    /// The built-in payment this is for, preferring the most specific.
    var commonPayment: CommonPayment? {
        CommonPayment.all
            .filter(matches)
            .max { $0.name.count < $1.name.count }
    }

    private func matches(_ common: CommonPayment) -> Bool {
        let name = Self.words(in: common.name)
        guard words.count >= name.count else { return false }
        // A company such as NOW or Three could be any word, so it only counts at the start.
        // A kind of payment has no cancel link, and can come later, as in Thames Water.
        let isShort = common.cancelURL != nil && name.count == 1 && name[0].count <= 5
        let starts = isShort ? 0...0 : 0...(words.count - name.count)
        return starts.contains { Array(words[$0..<($0 + name.count)]) == name }
    }

    /// How the bank says a row was paid, from a code in its own column or words in any of them.
    static func type(in row: [String]) -> PaymentType? {
        for cell in row {
            let text = words(in: cell).joined(separator: " ")
            if ["DD", "D D", "DDR"].contains(text) || text.hasPrefix("DD ") || text.contains("DIRECT DEBIT") { return .directDebit }
            if ["SO", "S O", "STO"].contains(text) || text.hasPrefix("STO ") || text.contains("STANDING ORDER") { return .standingOrder }
        }
        return nil
    }

    private static func words(in text: String) -> [String] {
        text.uppercased()
            .replacing("'", with: "")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// Whether a word is a number or a code, such as 8665797172 or P1A2B3, unlike O2.
    private static func isReference(_ word: String) -> Bool {
        let digits = word.count(where: \.isNumber)
        return digits == word.count || (digits >= 2 && word.count >= 4)
    }

    private static let bankWords: Set = [
        "DD", "DDR", "SO", "STO", "DIRECT", "DEBIT", "STANDING", "ORDER", "CARD", "VISA", "MASTERCARD", "POS",
        "CONTACTLESS", "PAYMENT", "PAYMENTS", "PURCHASE", "RECURRING", "AUTHORIZED", "AUTHORISED", "MANDATE",
        "REF", "REFERENCE", "TO", "ON", "FROM", "BILL", "BILLPAYMENT", "ACH", "WEB", "PAYPAL", "WWW", "HTTP", "HTTPS", "COM",
        "LTD", "LIMITED", "PLC", "INC", "LLC", "BP", "CD", "DEB", "BBP", "PYMT",
        "JAN", "FEB", "MAR", "APR", "JUN", "JUL", "AUG", "SEP", "SEPT", "OCT", "NOV", "DEC",
    ]
}
