import Foundation

extension Calculation {
    /// What payments of any frequency cost a year and a month. Leaves out the ones that no longer cost money.
    static func cost(
        of payments: [Payment], on now: Date, currency: Currency, calendar: Calendar = .current
    ) -> Calculation {
        let active = payments.active(on: now, calendar: calendar)
        let lines = PaymentFrequency.allCases.compactMap { frequency -> Line? in
            let group = active.filter { $0.frequency == frequency }
            guard let first = group.first else { return nil }
            let label: LocalizedStringResource = group.count == 1
                ? "\(first.name)" : "\(group.count) payments, \(String(localized: frequency.title).lowercased())"
            return yearlyLine(label, group.reduce(0) { $0 + $1.ownCost }, frequency, currency)
        }
        return cost(
            lines: lines, totals: PaymentTotals(payments: active, on: now, calendar: calendar),
            hasWeeks: active.contains { $0.frequency.isInWeeks },
            notes: shareNotes(for: active) + ["Payments you've cancelled, or that have ended, aren't counted."]
        )
    }

    /// The same for one price, which may not be saved yet.
    static func cost(name: String, amount: Decimal, frequency: PaymentFrequency, currency: Currency) -> Calculation {
        cost(
            lines: [yearlyLine("\(name)", amount, frequency, currency)],
            totals: PaymentTotals(amount: amount, frequency: frequency), hasWeeks: frequency.isInWeeks, notes: []
        )
    }

    private static func cost(
        lines: [Line], totals: PaymentTotals, hasWeeks: Bool, notes: [LocalizedStringResource]
    ) -> Calculation {
        Calculation(
            title: "Yearly and monthly cost",
            summary: "Spendz works out what you pay in a year, then divides it by 12 to get a month.",
            lines: lines,
            results: [
                Line("Yearly cost", .money(totals.yearlyCost)),
                Line("Monthly cost", detail: "Yearly cost ÷ 12", .money(totals.monthlyCost)),
            ],
            notes: (hasWeeks ? [weeksNote] : []) + notes
        )
    }

    private static func yearlyLine(
        _ label: LocalizedStringResource, _ amount: Decimal, _ frequency: PaymentFrequency, _ currency: Currency
    ) -> Line {
        Line(
            label, detail: timesAYear(amount, frequency, currency),
            .money(PaymentTotals(amount: amount, frequency: frequency).yearlyCost)
        )
    }

    private static func timesAYear(
        _ amount: Decimal, _ frequency: PaymentFrequency, _ currency: Currency
    ) -> LocalizedStringResource {
        "\(amount, format: .money(in: currency)) × \(frequency.paymentsPerYear.formatted()) a year"
    }

    static func upcoming(_ upcoming: UpcomingPayments, currency: Currency) -> Calculation {
        Calculation(
            title: "Still to leave",
            summary: "Every payment due from today to the end of this calendar week or month, added up.",
            lines: lines(for: upcoming.items, currency: currency),
            results: [Line("Still to leave", .money(upcoming.total))],
            notes: ["Payments due today are counted. Earlier ones aren't, because they have already left."]
                + shareNotes(for: upcoming.items.map(\.payment))
        )
    }

    /// A line for each payment, however many times it leaves.
    static func lines(for items: [UpcomingPayments.Item], sign: Decimal = 1, currency: Currency) -> [Line] {
        var seen: Set<UUID> = []
        return items.map(\.payment).filter { seen.insert($0.id).inserted }.map { payment in
            timesLine(payment, count: items.count { $0.payment.id == payment.id }, sign: sign, currency)
        }
    }

    static func timesLine(_ payment: Payment, count: Int, sign: Decimal = 1, _ currency: Currency) -> Line {
        Line(
            "\(payment.name)",
            detail: count == 1 ? nil : "\(payment.ownCost, format: .money(in: currency)) × \(count)",
            .money(sign * payment.ownCost * Decimal(count))
        )
    }

    static func cancelled(
        _ payments: [Payment], on now: Date, currency: Currency, calendar: Calendar = .current
    ) -> Calculation {
        let counted = payments
            .map { (payment: $0, count: CancelledSavings.missedCount(of: $0, on: now, calendar: calendar)) }
            .filter { $0.count > 0 }
        return Calculation(
            title: "Saved by cancelling",
            summary: "Spendz counts the times each payment would have left since you cancelled it, and adds up what they would have cost.",
            lines: counted.map { timesLine($0.payment, count: $0.count, currency) },
            results: [Line(
                "Saved so far", .money(CancelledSavings(payments: payments, on: now, calendar: calendar).amount)
            )],
            notes: [
                "A payment due on the day you cancelled counts as paid, so the saving starts with the next one.",
                "If the payment had an end date, nothing is counted after it.",
            ] + shareNotes(for: counted.map(\.payment))
        )
    }

    static func split(_ items: [SpendingSplit.Item]) -> Calculation {
        Calculation(
            title: "Essentials and subscriptions",
            summary: "Each payment goes into one group, and the groups add up to your monthly cost. The percentage is the group's part of that.",
            lines: items.map {
                Line($0.part.title, detail: "\($0.share, format: .percent.precision(.fractionLength(0))) of the total", .money($0.monthlyCost))
            },
            results: [Line("Monthly cost", .money(items.reduce(0) { $0 + $1.monthlyCost }))],
            notes: [
                "Essentials go by category: housing, utilities, phone and internet, insurance, transport, and loans. The type doesn't matter, so a phone plan saved as a subscription is still an essential.",
                "A payment that goes towards a savings goal isn't an essential.",
                "Of the rest, payments with the type Subscription are subscriptions. The others are everything else.",
            ]
        )
    }

    static func biggest(_ items: [BiggestPayments.Item], currency: Currency) -> Calculation {
        Calculation(
            title: "Biggest over a year",
            summary: "Spendz works out what each payment costs in a year, so a yearly bill can be compared with a weekly one. The five highest are shown.",
            lines: items.map {
                Line(
                    "\($0.payment.name)", detail: timesAYear($0.payment.ownCost, $0.payment.frequency, currency),
                    .money($0.yearlyCost)
                )
            },
            notes: shareNotes(for: items.map(\.payment))
        )
    }

    static func rises(_ rises: PriceRises, currency: Currency) -> Calculation {
        Calculation(
            title: "Price rises",
            summary: "Spendz compares what a payment costs in a year now with what it cost in a year at the first price you saved.",
            lines: rises.items.map { item in
                let now = PaymentTotals(amount: item.payment.amount, frequency: item.payment.frequency).yearlyCost
                let first = PaymentTotals(
                    amount: item.firstPrice.oldAmount, frequency: item.firstPrice.oldFrequency
                ).yearlyCost
                return Line(
                    "\(item.payment.name)",
                    detail: "\(now, format: .money(in: currency)) now, \(first, format: .money(in: currency)) at first",
                    .money(item.yearlyRise)
                )
            },
            results: [Line("More a year", .money(rises.yearlyTotal))],
            notes: (rises.items.contains { $0.payment.ownShare != nil }
                ? ["For a payment you share, the full prices are shown, but only your part of the rise is counted."] : [])
                + ["Payments that cost the same or less than at first aren't listed."]
        )
    }

    static func averageMonth(_ year: YearAhead, currency: Currency) -> Calculation {
        Calculation(
            title: "Average month",
            summary: "Spendz adds up every payment due over 12 months, starting with all of this month, then divides by 12.",
            lines: year.months.map {
                Line("\($0.start, format: .dateTime.month(.wide).year())", .money($0.total))
            },
            results: [
                Line("12 months together", .money(year.total)),
                Line("Average month", detail: "\(year.total, format: .money(in: currency)) ÷ 12", .money(year.monthlyAverage)),
                Line("Expensive from", detail: "A fifth more than average", .money(year.monthlyAverage * 6 / 5)),
            ],
            notes: [
                "This counts real payment dates. Some months have five weekly payments, so the total can differ a little from your yearly cost.",
                "A month is tight when its payments cost more than the pay and one-off money arriving in it. Everyday spending isn't counted.",
            ]
        )
    }

    static func setAside(_ year: YearAhead) -> Calculation {
        Calculation(
            title: "Set aside each month",
            summary: "Spendz adds up your yearly bills and divides them by 12. Put that much away each month and the money is there when they're due.",
            lines: year.yearlyBills.map { Line("\($0.payment.name)", .money($0.payment.ownCost)) },
            results: [
                Line("Yearly bills together", .money(year.yearlyBills.reduce(0) { $0 + $1.payment.ownCost })),
                Line("Set aside each month", detail: "Yearly bills ÷ 12", .money(year.monthlySetAside)),
            ],
            notes: ["If a bill is due in less than a year, you need to put away more for it the first time."]
                + shareNotes(for: year.yearlyBills.map(\.payment))
        )
    }
}

private extension PaymentFrequency {
    var isInWeeks: Bool { self == .weekly || self == .fortnightly }
}
