import Foundation

/// Which number comes first in a date such as 03/04/2026.
enum DateOrder: CaseIterable {
    case dayFirst, monthFirst

    var other: DateOrder { self == .dayFirst ? .monthFirst : .dayFirst }
}

extension Country {
    /// How dates are usually written there.
    var dateOrder: DateOrder { self == .unitedStates ? .monthFirst : .dayFirst }
}

/// A date as written in a statement, such as "03/04/2026", "3 Apr 26" or "2026-04-03T10:15:00".
struct StatementDate {
    private let year: Int
    private let first: Int
    private let second: Int
    /// Whether the text itself shows which part is the month.
    let hasKnownOrder: Bool

    /// Reads the three parts and ignores a time after them. Nil when the text doesn't start with a date.
    init?(_ text: String) {
        var parts: [Substring] = []
        var rest = text[...]
        while parts.count < 3, let character = rest.first {
            let part = rest.prefix { character.isLetter ? $0.isLetter : $0.isASCIIDigit }
            guard !part.isEmpty else { return nil }
            parts.append(part)
            rest = rest.dropFirst(part.count)
            if parts.count < 3 { rest = rest.drop { " /-.,".contains($0) } }
        }
        guard parts.count == 3, rest.first.map({ $0 == "T" || $0 == "," || $0.isWhitespace }) ?? true,
              parts.allSatisfy({ $0.count <= 9 }) else { return nil }

        // A day or month has one or two digits, unlike the 500 in 1,500.00.
        let numbers = parts.map { $0.count <= 2 ? Int($0).flatMap { (1...31).contains($0) ? $0 : nil } : nil }
        if let named = parts.firstIndex(where: { $0.first?.isLetter == true }) {
            guard named < 2, let month = Self.months.firstIndex(of: parts[named].prefix(3).lowercased()),
                  let day = numbers[1 - named], let year = Self.year(parts[2]) else { return nil }
            (self.year, first, second, hasKnownOrder) = (year, day, month + 1, true)
        } else if parts[0].count == 4 {
            guard let year = Self.year(parts[0]), let month = numbers[1], let day = numbers[2] else { return nil }
            (self.year, first, second, hasKnownOrder) = (year, day, month, true)
        } else {
            guard let year = Self.year(parts[2]), let first = numbers[0], let second = numbers[1] else { return nil }
            (self.year, self.first, self.second, hasKnownOrder) = (year, first, second, false)
        }
    }

    /// The start of the day. Nil when the order gives a day that doesn't exist, such as 31 February.
    func date(order: DateOrder, calendar: Calendar) -> Date? {
        let isDayFirst = hasKnownOrder || order == .dayFirst
        let components = DateComponents(year: year, month: isDayFirst ? second : first, day: isDayFirst ? first : second)
        return components.isValidDate(in: calendar) ? calendar.date(from: components) : nil
    }

    private static let months = [
        "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec",
    ]

    /// Two digits mean this century. Anything else must look like a recent year.
    private static func year(_ text: Substring) -> Int? {
        guard let number = Int(text) else { return nil }
        if text.count == 2 { return 2000 + number }
        return (1990...2100).contains(number) ? number : nil
    }
}
