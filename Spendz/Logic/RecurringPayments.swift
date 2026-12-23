import Foundation

/// Finds the payments that repeat in a statement, by grouping what was paid to one company and checking the gaps.
struct RecurringPayments {
    /// Likely ones first, then in alphabetical order.
    let items: [FoundPayment]

    init(transactions: [Statement.Transaction], existing: [Payment], calendar: Calendar = .current) {
        let finder = SeriesFinder(lastDay: transactions.map(\.date).max() ?? .distantPast, calendar: calendar)
        let groups = Dictionary(grouping: transactions.filter { $0.amountOut > 0 }) {
            PaymentDescription($0.description).key
        }
        items = groups.values
            .flatMap { finder.series(in: $0.sorted { $0.date < $1.date }) }
            .map { Self.payment(from: $0, existing: existing, calendar: calendar) }
            .sorted {
                $0.isSelected == $1.isSelected
                    ? $0.name.localizedStandardCompare($1.name) == .orderedAscending
                    : $0.isSelected
            }
    }

    private static func payment(from series: Series, existing: [Payment], calendar: Calendar) -> FoundPayment {
        let latest = series.latest
        let description = PaymentDescription(latest.description)
        let common = description.commonPayment
        // One with no cancel link is a kind of payment, such as Water, so the company's own name says more.
        let name = common?.cancelURL == nil ? description.name : common?.name ?? description.name
        let isAlreadyAdded = existing.contains {
            AccountName.isSame($0.name, name)
                || ($0.amount == latest.amountOut && $0.frequency == series.frequency
                    && series.frequency.usualDay(of: $0.paymentDate, calendar: calendar)
                        == series.frequency.usualDay(of: series.usualDate, calendar: calendar))
        }
        return FoundPayment(
            name: name,
            amount: latest.amountOut,
            frequency: series.frequency,
            paymentDate: series.usualDate,
            type: latest.type ?? common?.type ?? (series.hasSteadyAmount ? .subscription : .bill),
            category: common?.category ?? .other,
            cancelURL: common?.cancelURL,
            timesSeen: series.transactions.count,
            isAlreadyAdded: isAlreadyAdded,
            isSelected: series.isLikely && !isAlreadyAdded
        )
    }
}

/// Payments to one company that leave at a steady frequency, oldest first.
private struct Series {
    let transactions: [Statement.Transaction]
    let latest: Statement.Transaction
    let frequency: PaymentFrequency
    /// The latest date on the usual day, so one moved by a weekend doesn't shift the later ones.
    let usualDate: Date

    /// Whether no payment is more than double another.
    var hasSteadyAmount: Bool {
        let amounts = transactions.map(\.amountOut)
        return (amounts.max() ?? 0) <= (amounts.min() ?? 0) * 2
    }

    /// Twice could be a coincidence.
    var isLikely: Bool { transactions.count >= 3 && hasSteadyAmount }
}

private struct SeriesFinder {
    /// The last day the statement covers.
    let lastDay: Date
    let calendar: Calendar

    /// Usually one or none. One company can take several, such as two Apple subscriptions.
    func series(in transactions: [Statement.Transaction]) -> [Series] {
        // At a busy shop, two equal amounts a month apart are likely to be chance.
        let sameAmount = Dictionary(grouping: transactions, by: \.amountOut).values
            .filter { $0.count >= 3 }
            .compactMap { single(in: $0) }
            .sorted { $0.usualDate < $1.usualDate }
        // Amounts that take turns are separate payments. One that follows another is a price change.
        let overlap = sameAmount.contains { one in
            sameAmount.contains {
                $0.latest.amountOut != one.latest.amountOut
                    && $0.transactions[0].date < one.latest.date && one.transactions[0].date < $0.latest.date
            }
        }
        if !overlap, let whole = single(in: transactions) { return [whole].filter(isCurrent) }
        return sameAmount.filter(isCurrent)
    }

    private func single(in transactions: [Statement.Transaction]) -> Series? {
        guard let latest = transactions.last, transactions.count >= 2 else { return nil }
        let gaps = zip(transactions, transactions.dropFirst()).map {
            calendar.dateComponents([.day], from: $0.date, to: $1.date).day ?? 0
        }
        guard let frequency = PaymentFrequency.allCases.first(where: { frequency in
            gaps.allSatisfy(frequency.usualGap.contains)
        }) else { return nil }

        let amounts = transactions.map(\.amountOut)
        switch frequency {
        case .weekly, .fortnightly:
            // Regular shopping also looks weekly, but costs something different each time.
            guard transactions.count >= 3, Set(amounts).count * 2 <= amounts.count else { return nil }
        case .monthly, .quarterly, .yearly:
            // With only two, a similar amount is the only other sign.
            guard transactions.count >= 3 || (amounts.max() ?? 0) * 4 <= (amounts.min() ?? 0) * 5 else { return nil }
        }
        return Series(
            transactions: transactions,
            latest: latest,
            frequency: frequency,
            usualDate: usualDate(of: transactions.map(\.date), frequency: frequency) ?? latest.date
        )
    }

    private func usualDate(of dates: [Date], frequency: PaymentFrequency) -> Date? {
        let days = dates.map { frequency.usualDay(of: $0, calendar: calendar) }
        let counts = Dictionary(grouping: days) { $0 }.mapValues(\.count)
        let most = counts.values.max()
        return zip(dates, days).reversed().first { counts[$0.1] == most }?.0
    }

    /// Whether the next payment wasn't due before the statement ended, which would mean it has stopped.
    private func isCurrent(_ series: Series) -> Bool {
        let gap = calendar.dateComponents([.day], from: series.latest.date, to: lastDay).day ?? 0
        return gap <= series.frequency.usualGap.upperBound
    }
}

private extension PaymentFrequency {
    /// The days from one payment to the next, allowing for short months, weekends and bank holidays.
    var usualGap: ClosedRange<Int> {
        switch self {
        case .weekly: 5...9
        case .fortnightly: 12...16
        case .monthly: 26...36
        case .quarterly: 86...97
        case .yearly: 360...371
        }
    }

    /// The day of the week or month it leaves on.
    func usualDay(of date: Date, calendar: Calendar) -> Int {
        switch self {
        case .weekly, .fortnightly: calendar.component(.weekday, from: date)
        case .monthly, .quarterly, .yearly: calendar.component(.day, from: date)
        }
    }
}
