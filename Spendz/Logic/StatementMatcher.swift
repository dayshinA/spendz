import Foundation

/// Decides which money out on a statement belongs to which saved payment. Each charge goes to one payment at most.
struct StatementMatcher {
    /// Money that left the account.
    struct Charge {
        let date: Date
        let amount: Decimal
        /// The company as the bank writes it, without references.
        let name: String
    }

    /// A payment with the charges found for it.
    struct Match {
        let payment: Payment
        /// Every day it would leave around the statement's dates, even after it was cancelled.
        let dueDates: [Date]
        fileprivate let isActive: Bool
        /// Whether it leaves from an account other than the statement's.
        fileprivate let isElsewhere: Bool
        fileprivate let names: Set<String>
        fileprivate(set) var chargesByDueDate: [Date: Charge] = [:]
        /// Charges under its name that aren't near a day it was due.
        fileprivate(set) var otherCharges: [Charge] = []
        /// Charges under its name that could just as well be shopping.
        fileprivate(set) var unclearCharges = 0
        /// The name it was found under when only the amount and the day match.
        fileprivate(set) var guessedName: String?
        /// Whether no other company took the same amount around the same days.
        fileprivate(set) var isGuessLikely = false

        /// Oldest first.
        var charges: [Charge] {
            (chargesByDueDate.values + otherCharges).sorted { $0.date < $1.date }
        }
    }

    private(set) var matches: [Match]
    /// The charges that belong to no payment, oldest first.
    var unmatched: [Charge] { free.sorted().map { charges[$0] } }

    private let charges: [Charge]
    private var free: Set<Int>
    private let calendar: Calendar

    /// `chosenNames` holds the names the user has just picked, by the payment's id.
    init(statement: Statement, payments: [Payment], account: Account?, chosenNames: [UUID: String], on today: Date) {
        let calendar = statement.calendar
        let charges = statement.transactions.filter { $0.amountOut > 0 }.map {
            Charge(date: $0.date, amount: $0.amountOut, name: PaymentDescription($0.description).key)
        }
        let names = Set(charges.map(\.name))
        self.calendar = calendar
        self.charges = charges
        free = Set(charges.indices)
        matches = payments.map { payment in
            Match(
                payment: payment,
                dueDates: Self.dueDates(of: payment, around: statement.periods, calendar: calendar),
                isActive: payment.isActive(on: today, calendar: calendar),
                isElsewhere: account != nil && payment.paidFrom != nil && payment.paidFrom?.id != account?.id,
                names: names.filter { Self.isName($0, of: payment, chosen: chosenNames[payment.id]) }
            )
        }
        // The likeliest owners choose first.
        .sorted { ($0.isActive ? 0 : 2) + ($0.isElsewhere ? 1 : 0) < ($1.isActive ? 0 : 2) + ($1.isElsewhere ? 1 : 0) }

        matchNearDueDates { $0.names.contains($1.name) && $0.payment.amount == $1.amount }
        matchSameAmounts()
        matchNearDueDates { $0.names.contains($1.name) }
        matchOtherDays()
        guessFromAmounts()
    }

    // MARK: - Names and dates

    private static func isName(_ name: String, of payment: Payment, chosen: String?) -> Bool {
        if let chosen { return name == chosen }
        if name == payment.bankName { return true }
        let company = PaymentDescription(name)
        if AccountName.isSame(company.companyName, payment.name) { return true }
        // "Acme Gym" is also "ACME GYM LEEDS", but one word such as Apple could be anything that company sells.
        let words = PaymentDescription(payment.name).words
        return words == company.words || (words.count >= 2 && company.words.starts(with: words))
    }

    private static func dueDates(of payment: Payment, around periods: [ClosedRange<Date>], calendar: Calendar) -> [Date] {
        guard let first = periods.first?.lowerBound, let last = periods.map(\.upperBound).max(),
              let start = calendar.date(byAdding: .day, value: -payment.frequency.daysLate, to: first),
              let end = calendar.date(byAdding: .day, value: payment.frequency.daysEarly + 1, to: last) else { return [] }
        // The saved date can be the next one, so the pattern is carried back.
        return PaymentSchedule(firstDate: payment.paymentDate, frequency: payment.frequency, calendar: calendar)
            .dates(from: start, to: end, includingEarlier: true)
    }

    private func isNear(_ charge: Charge, _ dueDate: Date, _ frequency: PaymentFrequency) -> Bool {
        let days = calendar.dateComponents([.day], from: dueDate, to: charge.date).day ?? .max
        return (-frequency.daysEarly...frequency.daysLate).contains(days)
    }

    // MARK: - Matching, surest first

    private mutating func matchNearDueDates(_ belongs: (Match, Charge) -> Bool) {
        for index in matches.indices {
            let match = matches[index]
            for dueDate in match.dueDates where match.chargesByDueDate[dueDate] == nil {
                let closest = free.sorted()
                    .filter { isNear(charges[$0], dueDate, match.payment.frequency) && belongs(match, charges[$0]) }
                    .min { distance(charges[$0], from: match.payment, dueDate) < distance(charges[$1], from: match.payment, dueDate) }
                guard let closest else { continue }
                free.remove(closest)
                matches[index].chargesByDueDate[dueDate] = charges[closest]
            }
        }
    }

    private func distance(_ charge: Charge, from payment: Payment, _ dueDate: Date) -> (Decimal, TimeInterval) {
        (abs(charge.amount - payment.amount), abs(charge.date.timeIntervalSince(dueDate)))
    }

    private mutating func matchSameAmounts() {
        for index in matches.indices {
            let match = matches[index]
            take(free.filter { match.names.contains(charges[$0].name) && charges[$0].amount == match.payment.amount }, for: index)
        }
    }

    /// Accepts a different day and amount only when there are few enough charges to be the payment, not shopping.
    private mutating func matchOtherDays() {
        for index in matches.indices {
            let match = matches[index]
            let named = free.filter { match.names.contains(charges[$0].name) }
            if match.isActive, match.charges.isEmpty, named.count <= max(1, match.dueDates.count) {
                take(named, for: index)
            } else {
                matches[index].unclearCharges = named.count
            }
        }
    }

    /// Looks for the same amount on the right days when no company has the payment's name.
    private mutating func guessFromAmounts() {
        let known = matches.reduce(into: Set<String>()) { $0.formUnion($1.names) }
        for index in matches.indices {
            let match = matches[index]
            guard match.names.isEmpty, !match.isElsewhere else { continue }
            let options = free.sorted().filter { option in
                charges[option].amount == match.payment.amount && !known.contains(charges[option].name)
                    && match.dueDates.contains { isNear(charges[option], $0, match.payment.frequency) }
            }
            let counts = Dictionary(grouping: options) { charges[$0].name }.mapValues(\.count)
            guard let name = counts.max(by: { ($0.value, $1.key) < ($1.value, $0.key) })?.key else { continue }
            matches[index].guessedName = name
            matches[index].isGuessLikely = counts.count == 1
            for dueDate in match.dueDates {
                guard let option = options.first(where: {
                    free.contains($0) && charges[$0].name == name && isNear(charges[$0], dueDate, match.payment.frequency)
                }) else { continue }
                free.remove(option)
                matches[index].chargesByDueDate[dueDate] = charges[option]
            }
        }
    }

    private mutating func take(_ taken: Set<Int>, for index: Int) {
        free.subtract(taken)
        matches[index].otherCharges += taken.sorted().map { charges[$0] }
    }
}

extension PaymentFrequency {
    /// How long after its day a payment can leave, because of weekends and bank holidays.
    var daysLate: Int { isShort ? 3 : 5 }

    /// How long before its day a payment can leave. Some banks pay before a weekend, not after it.
    var daysEarly: Int { isShort ? 1 : 3 }

    private var isShort: Bool { self == .weekly || self == .fortnightly }
}
