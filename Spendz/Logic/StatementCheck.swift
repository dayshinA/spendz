import Foundation

/// What a statement says about the saved payments: new prices, cancelled payments still charging, and ones that didn't leave.
/// Nothing is changed until `apply` is called on what the user agrees to.
struct StatementCheck {
    typealias Charge = StatementMatcher.Charge

    struct NewPrice: Identifiable {
        let payment: Payment
        let amount: Decimal
        /// The first day it left at this price.
        let since: Date
        /// The user's part of it, split the way the old price was. Nil when it isn't shared.
        let ownShare: Decimal?
        /// False when the statement is old, or the amount so different that it may be something else.
        let isLikely: Bool

        var id: UUID { payment.id }
    }

    struct StillCharging: Identifiable {
        let payment: Payment
        /// The latest one since it stopped.
        let charge: Charge

        var id: UUID { payment.id }
    }

    struct Missing: Identifiable {
        let payment: Payment
        let dates: [Date]

        var id: UUID { payment.id }
    }

    /// A company's name on the statement, to remember for a payment.
    struct NewName: Identifiable {
        let payment: Payment
        let name: String
        let isLikely: Bool

        var id: UUID { payment.id }
    }

    /// A payment that left as expected.
    struct Found: Identifiable {
        let payment: Payment
        let charge: Charge

        var id: UUID { payment.id }
    }

    private(set) var newPrices: [NewPrice] = []
    private(set) var stillCharging: [StillCharging] = []
    private(set) var missing: [Missing] = []
    private(set) var newNames: [NewName] = []
    private(set) var found: [Found] = []
    /// Cancelled or ended payments that would have left by now, and didn't.
    private(set) var stopped: [Payment] = []
    /// Payments that weren't found, and have no account to say whether they should have been.
    private(set) var withoutAccount: [Payment] = []
    /// The latest charge of each company that belongs to no payment.
    let unmatched: [Charge]

    init(statement: Statement, payments: [Payment], account: Account?, chosenNames: [UUID: String] = [:], on today: Date) {
        let calendar = statement.calendar
        let periods = statement.periods
        let matcher = StatementMatcher(
            statement: statement, payments: payments, account: account, chosenNames: chosenNames, on: today
        )
        unmatched = Dictionary(matcher.unmatched.map { ($0.name, $0) }) { $1 }.values.sorted { $0.name < $1.name }

        for match in matcher.matches.sorted(by: { $0.payment.name.localizedStandardCompare($1.payment.name) == .orderedAscending }) {
            let payment = match.payment
            // Late ones can fall outside the statement, so only days it fully covers count.
            let covered = match.dueDates.filter { day in
                guard let latest = calendar.date(byAdding: .day, value: payment.frequency.daysLate, to: day) else { return false }
                return periods.contains { $0.contains(day) && $0.contains(latest) }
            }

            if payment.isActive(on: today, calendar: calendar) {
                if let charge = match.charges.last {
                    if let price = Self.newPrice(of: match, today: today, calendar: calendar) {
                        newPrices.append(price)
                    } else {
                        found.append(Found(payment: payment, charge: charge))
                    }
                }
                let dates = Self.missingDates(of: match, covered: covered, calendar: calendar)
                if !dates.isEmpty {
                    if payment.paidFrom == nil {
                        withoutAccount.append(payment)
                    } else if let account, payment.paidFrom?.id == account.id {
                        missing.append(Missing(payment: payment, dates: dates))
                    }
                }
            } else if let stopDay = payment.stopDay(calendar: calendar) {
                if let charge = Self.chargeSinceStopping(match, stopDay: stopDay, calendar: calendar) {
                    stillCharging.append(StillCharging(payment: payment, charge: charge))
                } else {
                    let isElsewhere = account != nil && payment.paidFrom != nil && payment.paidFrom?.id != account?.id
                    if !isElsewhere, covered.contains(where: { $0 > stopDay }) { stopped.append(payment) }
                    // Its name only matters while it is still charging.
                    if chosenNames[payment.id] == nil { continue }
                }
            }

            if let name = chosenNames[payment.id] ?? match.guessedName, name != payment.bankName {
                newNames.append(NewName(
                    payment: payment, name: name, isLikely: chosenNames[payment.id] != nil || match.isGuessLikely
                ))
            }
        }
    }

    /// Compares the full price, as that is what leaves the account when a payment is shared.
    private static func newPrice(of match: StatementMatcher.Match, today: Date, calendar: Calendar) -> NewPrice? {
        let payment = match.payment
        let charges = match.charges
        // Someone sending only their share of a bill hasn't seen its price change.
        guard let latest = charges.last, latest.amount != payment.amount, latest.amount != payment.ownShare else { return nil }
        // An old statement shows an old price, which the user has changed since.
        if let changedAt = payment.priceHistory.first?.changedAt, calendar.startOfDay(for: changedAt) > latest.date { return nil }

        let since = charges.reversed().prefix { $0.amount == latest.amount }.last?.date ?? latest.date
        let age = calendar.dateComponents([.day], from: latest.date, to: today).day ?? 0
        let isRecent = age <= max(60, payment.frequency.usualGap.upperBound)
        let isSimilar = max(latest.amount, payment.amount) <= min(latest.amount, payment.amount) * 2
        return NewPrice(
            payment: payment,
            amount: latest.amount,
            since: since,
            ownShare: payment.ownShare.map { ($0 * latest.amount / payment.amount).rounded(scale: 2, .plain) },
            isLikely: isRecent && isSimilar
        )
    }

    /// The covered days with no charge, from when the payment starts or its free trial ends.
    private static func missingDates(of match: StatementMatcher.Match, covered: [Date], calendar: Calendar) -> [Date] {
        let start = calendar.startOfDay(for: max(match.payment.paymentDate, match.payment.trialEndDate ?? .distantPast))
        let dates = covered.filter { $0 >= start && match.chargesByDueDate[$0] == nil }
        // It may have left on another day instead.
        return Array(dates.dropFirst(match.otherCharges.count + match.unclearCharges))
    }

    /// The latest charge after the payment stopped, leaving out a late one that was due before.
    private static func chargeSinceStopping(
        _ match: StatementMatcher.Match, stopDay: Date, calendar: Calendar
    ) -> Charge? {
        let due = match.chargesByDueDate.filter { $0.key > stopDay && $0.value.date > stopDay }.map(\.value)
        let lastLateDay = calendar.date(byAdding: .day, value: match.payment.frequency.daysLate, to: stopDay) ?? stopDay
        return (due + match.otherCharges.filter { $0.date > lastLateDay }).max { $0.date < $1.date }
    }
}

extension StatementCheck.NewPrice {
    /// Saves the new price, which keeps the old one in the payment's history.
    func apply() {
        payment.changePrice(to: amount, frequency: payment.frequency, on: since)
        payment.ownShare = ownShare
        payment.updatedAt = .now
    }
}

extension StatementCheck.StillCharging {
    /// Counts the payment again.
    func apply(on today: Date) {
        payment.cancelledAt = nil
        if payment.hasEnded(on: today) { payment.endDate = nil }
        payment.updatedAt = .now
    }
}

extension StatementCheck.NewName {
    /// Remembers the name for the next statement.
    func apply() {
        payment.bankName = name
        payment.updatedAt = .now
    }
}

private extension Payment {
    /// The last day it could leave the account. Nil when it carries on.
    func stopDay(calendar: Calendar) -> Date? {
        [cancelledAt, endDate].compactMap { $0 }.min().map { calendar.startOfDay(for: $0) }
    }
}
