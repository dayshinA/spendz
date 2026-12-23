import Foundation

/// Reads amounts the way banks write them, such as "-£1,200.00", "(9.99)", "GHS 50.00" and "9.99 DR".
enum StatementAmount {
    /// Returns nil unless the whole text is an amount. Money marked DR is negative.
    static func parse(_ text: String, decimalSeparator: Character) -> Decimal? {
        guard let parts = split(text) else { return nil }
        let halves = parts.number.split(separator: decimalSeparator, omittingEmptySubsequences: false)
        guard halves.count <= 2, let whole = halves.first else { return nil }

        let groups = whole.split(omittingEmptySubsequences: false) { !$0.isASCIIDigit }
        // Every group after a thousands separator has three digits, which rules out dates and sort codes.
        guard groups.dropFirst().allSatisfy({ $0.count == 3 }),
              groups.count == 1 || (1...3).contains(groups[0].count)
        else { return nil }
        let fraction = halves.count == 2 ? halves[1] : ""
        guard fraction.allSatisfy(\.isASCIIDigit), !(groups.joined() + fraction).isEmpty,
              let value = Decimal(string: "0\(groups.joined()).\(fraction)0", locale: Locale(identifier: "en_US_POSIX"))
        else { return nil }
        return parts.isNegative ? -value : value
    }

    /// Works out whether the amounts use a point or a comma before the pence.
    static func decimalSeparator(in texts: some Sequence<String>) -> Character {
        var points = 0
        var commas = 0
        for text in texts {
            guard let number = split(text)?.number,
                  let last = number.lastIndex(where: { $0 == "." || $0 == "," }) else { continue }
            let hasBoth = number.contains(".") && number.contains(",")
            // Three digits after the only separator could be thousands, so that says nothing.
            guard hasBoth || (1...2).contains(number.distance(from: last, to: number.endIndex) - 1) else { continue }
            if number[last] == "." { points += 1 } else { commas += 1 }
        }
        return commas > points ? "," : "."
    }

    /// Separates the digits from the signs and the currency. Nil when there is anything else in the text.
    private static func split(_ text: String) -> (number: String, isNegative: Bool)? {
        // Most cells that aren't amounts are words, so this skips them quickly.
        guard text.count <= 30, text.contains(where: \.isASCIIDigit) else { return nil }
        var letters = ""
        var number = ""
        var isNegative = false
        var hasEnded = false
        for character in text {
            switch character {
            case "-", "−", "–":
                isNegative = true
                hasEnded = !number.isEmpty
            case "(": isNegative = true
            case ")", "+": break
            case ".", ",", "'", "’": number.append(character)
            case _ where character.isASCIIDigit:
                // A dash between digits belongs to a sort code or a date.
                guard !hasEnded else { return nil }
                number.append(character)
            case _ where character.isLetter: letters.append(character)
            case _ where character.isWhitespace || character.isCurrencySymbol: break
            default: return nil
            }
        }
        letters = letters.uppercased()
        if letters.hasSuffix("DR") {
            isNegative = true
            letters.removeLast(2)
        } else if letters.hasSuffix("CR") {
            letters.removeLast(2)
        }
        // "GH" is what is left of GH₵.
        guard ["", "GH"].contains(letters) || currencyCodes.contains(letters) else { return nil }
        return (number, isNegative)
    }

    private static let currencyCodes = Set(Locale.commonISOCurrencyCodes)
}

extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
