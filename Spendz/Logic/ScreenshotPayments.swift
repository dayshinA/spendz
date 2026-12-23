import CoreGraphics
import Foundation

/// Finds the payments listed in screenshots, such as a bank's direct debits or the App Store's subscriptions.
/// Each amount is one payment, and the gaps between the lines show which text belongs to it.
struct ScreenshotPayments {
    /// In the order they appear, without ones that have ended.
    let items: [FoundPayment]

    init(
        screens: [[ScreenshotText]], existing: [Payment], country: Country,
        calendar: Calendar = .current, today: Date = .now
    ) {
        let screens = screens.map { ScreenshotLine.lines(from: $0) }
        let separator = StatementAmount.decimalSeparator(in: screens.joined().compactMap(\.amount))
        let dates = ScreenshotDates(country: country, calendar: calendar, today: today)

        var entries: [ScreenshotEntry] = []
        for screen in screens {
            // Screenshots of one long list often overlap, but one screen can list two equal payments.
            let earlier = entries
            for entry in Self.sections(in: screen).flatMap(Self.entries) where !entry.hasEnded {
                if let match = earlier.firstIndex(where: { $0.name == entry.name && $0.amount == entry.amount }) {
                    entries[match].fillGaps(from: entry)
                } else {
                    entries.append(entry)
                }
            }
        }
        items = entries.compactMap { entry in
            guard let amount = StatementAmount.parse(entry.amount, decimalSeparator: separator), amount != 0 else { return nil }
            let common = PaymentDescription(entry.name).commonPayment
            let name = common?.cancelURL == nil ? Self.tidy(entry.name) : common?.name ?? entry.name
            let date = entry.dates.lazy.compactMap(dates.date).first
            let isAlreadyAdded = FoundPayment.isAdded(
                name: name, amount: abs(amount), frequency: entry.frequency, date: date, in: existing, calendar: calendar
            )
            return FoundPayment(
                name: name,
                amount: abs(amount),
                frequency: entry.frequency,
                paymentDate: date,
                type: entry.type ?? common?.type ?? .subscription,
                category: common?.category ?? .other,
                cancelURL: common?.cancelURL,
                timesSeen: nil,
                isAlreadyAdded: isAlreadyAdded,
                isSelected: !isAlreadyAdded
            )
        }
    }

    /// Banks often write names in capitals with their own wording around them. Other names are kept as they are.
    private static func tidy(_ name: String) -> String {
        name == name.uppercased() ? PaymentDescription(name).name : name
    }

    // MARK: - Sections

    private struct Section {
        var type: PaymentType?
        var hasEnded = false
        var lines: [ScreenshotLine] = []
    }

    /// Splits a screen at headings such as "Standing orders" and "Inactive".
    private static func sections(in lines: [ScreenshotLine]) -> [Section] {
        var sections = [Section()]
        for (index, line) in lines.enumerated() {
            let above = index > 0 ? lines[index - 1].gap(to: line) : .infinity
            let below = index + 1 < lines.count ? line.gap(to: lines[index + 1]) : 0
            guard line.isTitle || (line.isStatus && above >= below) else {
                sections[sections.count - 1].lines.append(line)
                continue
            }
            let types = line.titleTypes
            sections.append(Section(
                type: types.isEmpty ? sections[sections.count - 1].type : types.count == 1 ? types[0] : nil,
                hasEnded: line.saysEnded
            ))
        }
        return sections
    }

    // MARK: - Entries

    private static func entries(in section: Section) -> [ScreenshotEntry] {
        let lines = section.lines
        let amounts = lines.indices.filter { lines[$0].amount != nil }
        guard let first = amounts.first, let last = amounts.last else { return [] }

        let starts = zip(amounts, amounts.dropFirst()).map { boundary(in: lines, from: $0, to: $1) }
        // Text further from the first and last payments than they are from the others isn't part of them.
        let limit = starts.map { lines[$0 - 1].gap(to: lines[$0]) }.min() ?? lines[first].frame.height * 1.5
        var start = first
        while start > 0, lines[start - 1].gap(to: lines[start]) < limit { start -= 1 }
        var end = last + 1
        while end < lines.count, lines[end - 1].gap(to: lines[end]) < limit { end += 1 }
        // When every other name is beside its amount, anything above the first one is the top of the screen.
        let others = zip(starts, amounts.dropFirst())
        if !starts.isEmpty, lines[first].name != nil, others.allSatisfy({ $0 == $1 && lines[$1].name != nil }) { start = first }

        var entries: [ScreenshotEntry] = []
        for (from, to) in zip([start] + starts, starts + [end]) {
            let group = Array(lines[from..<to])
            if let entry = ScreenshotEntry(lines: group, type: section.type, hasEnded: section.hasEnded) {
                entries.append(entry)
            } else if !entries.isEmpty {
                // An amount with no name, such as "Last paid £9.99", says more about the payment above.
                entries[entries.count - 1].addDetails(from: group)
            }
        }
        return entries
    }

    /// The first line of the second payment, which follows the widest gap.
    private static func boundary(in lines: [ScreenshotLine], from: Int, to: Int) -> Int {
        let gaps = (from + 1...to).map { (index: $0, gap: lines[$0 - 1].gap(to: lines[$0])) }
        let widest = gaps.map(\.gap).max() ?? 0
        // Between equal gaps, a name beside the amount is the start.
        if lines[to].name != nil, let last = gaps.last, last.gap >= widest * 0.9 { return to }
        return gaps.first { $0.gap == widest }?.index ?? to
    }
}

/// One payment as written in a screenshot.
private struct ScreenshotEntry {
    let name: String
    let amount: String
    private(set) var type: PaymentType?
    private(set) var frequency: PaymentFrequency?
    /// The best one first.
    private(set) var dates: [ScreenshotLine.WrittenDate] = []
    private(set) var hasEnded: Bool

    /// Nil when nothing says who is paid.
    init?(lines: [ScreenshotLine], type: PaymentType?, hasEnded: Bool) {
        guard let name = lines.lazy.compactMap(\.name).first, let amount = lines.lazy.compactMap(\.amount).first else { return nil }
        self.name = name
        self.amount = amount
        self.type = type
        self.hasEnded = hasEnded
        addDetails(from: lines)
    }

    mutating func addDetails(from lines: [ScreenshotLine]) {
        for line in lines {
            type = PaymentDescription.type(in: [line.details]) ?? type
            // The name can hold such a word itself, as The Week does.
            frequency = frequency ?? ScreenshotFrequency.find(in: line.name == name ? line.details : line.text)
            hasEnded = hasEnded || line.saysEnded
            dates += line.dates
        }
        dates.sort { !$0.isPast && $1.isPast }
    }

    mutating func fillGaps(from other: ScreenshotEntry) {
        type = type ?? other.type
        frequency = frequency ?? other.frequency
        dates += other.dates
    }
}

/// Text at one height on the screen, split into a name, an amount, dates and everything else.
private struct ScreenshotLine {
    struct WrittenDate {
        let text: String
        /// Whether it is a payment that was already made.
        let isPast: Bool
    }

    let frame: CGRect
    /// All of it, in lower case.
    let text: String
    /// Without the name, the amount or the dates, in lower case.
    let details: String
    let name: String?
    /// As written, without its currency.
    let amount: String?
    let dates: [WrittenDate]

    func gap(to next: ScreenshotLine) -> CGFloat { max(0, frame.minY - next.frame.maxY) }

    // MARK: Reading

    /// Every line from top to bottom, without the letters in logos.
    static func lines(from texts: [ScreenshotText]) -> [ScreenshotLine] {
        var rows: [[ScreenshotText]] = []
        for text in texts.sorted(by: { $0.frame.midY > $1.frame.midY }) {
            if let first = rows.last?.first, abs(first.frame.midY - text.frame.midY) < min(first.frame.height, text.frame.height) / 2 {
                rows[rows.count - 1].append(text)
            } else {
                rows.append([text])
            }
        }
        // Names and details share a left edge, and a logo sits before it.
        let edges = Dictionary(grouping: rows.joined().filter { $0.frame.minX < 0.4 }) { ($0.frame.minX * 50).rounded() }
        let edge = edges.max { ($0.value.count, $0.key) < ($1.value.count, $1.key) }.map { $0.value.map(\.frame.minX).min() ?? 0 } ?? 0
        return rows.compactMap { row in
            let pieces = row.filter { $0.frame.maxX > edge }.sorted { $0.frame.minX < $1.frame.minX }
            return pieces.isEmpty ? nil : ScreenshotLine(pieces)
        }
    }

    private init(_ pieces: [ScreenshotText]) {
        frame = pieces.dropFirst().reduce(pieces[0].frame) { $0.union($1.frame) }
        text = pieces.map { $0.text.lowercased() }.joined(separator: " ")

        var name: String?
        var amount: String?
        var dates: [WrittenDate] = []
        var details: [String] = []
        var label: [String] = []
        for piece in pieces {
            var rest: [String] = []
            var words = piece.text.split(whereSeparator: \.isWhitespace).map(String.init)[...]
            while let word = words.first {
                if let found = ScreenshotDates.date(startingIn: words) {
                    if label.allSatisfy({ !Self.setUpWords.contains($0) }) {
                        dates.append(WrittenDate(text: found.text, isPast: label.contains(where: Self.pastWords.contains)))
                    }
                    label = []
                    words = words.dropFirst(found.count)
                    continue
                }
                if let found = Self.amount(in: word) {
                    amount = amount ?? found.number
                    details.append(found.suffix.lowercased())
                } else {
                    rest.append(word)
                    label += Self.letters(in: word)
                }
                words = words.dropFirst()
            }
            // "Netflix • Monthly" is a name and a detail.
            for part in rest.split(whereSeparator: { ["•", "·", "|"].contains($0) }) {
                let words = part.flatMap(Self.letters)
                if name == nil, words.contains(where: { !Self.detailWords.contains($0) }) {
                    name = part.joined(separator: " ").trimmingCharacters(in: Self.edges)
                } else {
                    details.append(part.joined(separator: " ").lowercased())
                }
            }
        }
        // A total isn't a payment.
        let isTotal = !Set(Self.letters(in: text)).isDisjoint(with: ["total", "balance"])
        self.amount = isTotal ? nil : amount
        self.name = isTotal ? nil : name
        self.dates = dates
        self.details = details.joined(separator: " ")
    }

    /// Reads "£9.99", "GH₵50.00" and "$9.99/mo". A number alone needs its pence, unlike a reference.
    private static func amount(in word: String) -> (number: String, suffix: String)? {
        guard let match = word.wholeMatch(of: /[-−–(]?(GH[S₵¢C€]?|[£$€₵¢])?(\d[\d.,]*\d|\d)(.*)/) else { return nil }
        let (_, currency, number, suffix) = match.output
        guard currency != nil || (number.contains(/[.,]\d{2}$/) && suffix.first?.isLetter != true),
              suffix.first.map({ $0 != "%" && $0 != ":" }) ?? true,
              StatementAmount.parse(String(number), decimalSeparator: ".") != nil
                || StatementAmount.parse(String(number), decimalSeparator: ",") != nil
        else { return nil }
        return (String(number), String(suffix))
    }

    static func letters(in text: String) -> [String] {
        text.lowercased().split { !$0.isLetter }.map(String.init)
    }

    // MARK: Headings

    /// A heading such as "Your direct debits".
    var isTitle: Bool {
        let words = Self.letters(in: text)
        return amount == nil && dates.isEmpty && words.allSatisfy(Self.titleWords.contains) && !titleTypes.isEmpty
    }

    /// "Active" or "Cancelled" alone, which is either a heading or part of a payment.
    var isStatus: Bool {
        let words = Self.letters(in: text)
        return amount == nil && dates.isEmpty && words.count == 1 && (saysEnded || words == ["active"])
    }

    var saysEnded: Bool {
        !Set(Self.letters(in: details + " " + (isTitle ? text : ""))).isDisjoint(with: Self.endedWords)
    }

    var titleTypes: [PaymentType] {
        let words = Set(Self.letters(in: text))
        return [("debits", PaymentType.directDebit), ("orders", .standingOrder), ("subscriptions", .subscription)]
            .filter { words.contains($0.0) }.map(\.1)
    }

    // MARK: Words

    private static let edges = CharacterSet(charactersIn: " -–—,:;.>›<‹")
    private static let endedWords: Set = ["expired", "expires", "cancelled", "canceled", "inactive", "ended"]
    private static let pastWords: Set = ["last", "paid", "taken", "collected", "previous", "latest"]
    private static let setUpWords: Set = ["since", "started", "created", "set", "joined", "opened"]
    private static let titleWords: Set = endedWords.union([
        "active", "your", "my", "all", "direct", "debits", "standing", "orders", "subscriptions", "and", "regular",
        "recurring", "scheduled", "upcoming", "payments",
    ])
    /// Words that say something about a payment, but not who is paid.
    private static let detailWords = endedWords.union(pastWords).union(setUpWords).union(titleWords).union([
        "payment", "pay", "next", "due", "on", "in", "at", "a", "to", "from", "by", "of", "up", "for", "date", "first",
        "renews", "renew", "renewal", "amount", "price", "cost", "ref", "reference", "number", "account", "mandate", "debit",
        "order", "card", "subscription", "dd", "so", "status", "type", "frequency", "estimated", "usually", "about",
        "today", "tomorrow", "yesterday", "this", "day", "days", "per", "every", "each", "p", "m", "mo", "month", "months",
        "monthly", "week", "weeks", "weekly", "wk", "fortnight", "fortnightly", "quarter", "quarterly", "year", "years", "yearly",
        "yr", "annual", "annually", "mon", "tue", "wed", "thu", "fri", "sat", "monday", "tuesday", "wednesday", "thursday",
        "friday", "saturday", "sunday", "you", "spend", "view", "manage", "details", "edit", "search", "cancel",
        "st", "nd", "rd", "th", "gbp", "ghs", "usd",
    ])
}

/// How often a payment is made, as written on a screen.
private enum ScreenshotFrequency {
    /// Nil when it isn't given, or is one the app doesn't offer, such as every four weeks.
    static func find(in text: String) -> PaymentFrequency? {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
            // When it is due, rather than how often.
            .replacing(/\b(in \d+|this|next|last) (day|week|month|year)s?\b/, with: "")
        if words.contains(/\b(fortnight(ly)?|biweekly|(2|two) weeks)\b/) { return .fortnightly }
        if words.contains(/\b(quarter(ly)?|(3|three) months)\b/) { return .quarterly }
        if words.contains(/\b(12 months|1 year|(per|a|every|each) year|yearly|annual(ly)?|yr|year)\b/) { return .yearly }
        if words.contains(/\b(\d+|four|six) (weeks|months|years)\b/) { return nil }
        if words.contains(/\b(month(ly)?|mo|p m)\b/) { return .monthly }
        if words.contains(/\b(week(ly)?|wk)\b/) { return .weekly }
        return nil
    }
}

/// Reads dates on a screen, which often leave out the year.
private struct ScreenshotDates {
    let country: Country
    let calendar: Calendar
    let today: Date

    /// A date in the first words, such as "5 Jan", "January 5th" or "05/01/2027".
    static func date(startingIn words: ArraySlice<String>) -> (text: String, count: Int)? {
        for count in [3, 2, 1] where words.count >= count {
            let text = words.prefix(count).joined(separator: " ")
                .replacing(/(\d)(st|nd|rd|th)\b/) { "\($0.output.1)" }
                .trimmingCharacters(in: CharacterSet(charactersIn: ",.;()"))
            let names = text.lowercased().split { !$0.isLetter }
            guard names.count <= 1, names.allSatisfy(isMonth) else { continue }
            if StatementDate(text) != nil { return (text, count) }
            // Two digits each, unlike 24/7.
            if !names.isEmpty || text.contains(/^\d\d[\/\-]\d\d$/), StatementDate("\(text) 2024") != nil { return (text, count) }
        }
        return nil
    }

    private static func isMonth(_ word: Substring) -> Bool {
        word.count >= 3 && [
            "january", "february", "march", "april", "may", "june", "july", "august", "september", "october",
            "november", "december",
        ].contains { $0.hasPrefix(word) }
    }

    func date(_ written: ScreenshotLine.WrittenDate) -> Date? {
        if let date = StatementDate(written.text) { return day(date) }
        let year = calendar.component(.year, from: today)
        let dates = (year - 1...year + 1).compactMap { StatementDate("\(written.text) \($0)").flatMap(day) }
        if written.isPast { return dates.last { $0 <= today } }
        // The nearest, as the screenshot can be a few weeks old.
        return dates.min { abs($0.timeIntervalSince(today)) < abs($1.timeIntervalSince(today)) }
    }

    private func day(_ date: StatementDate) -> Date? {
        let usual: DateOrder = country == .unitedStates ? .monthFirst : .dayFirst
        return date.date(order: usual, calendar: calendar)
            ?? date.date(order: usual == .dayFirst ? .monthFirst : .dayFirst, calendar: calendar)
    }
}
