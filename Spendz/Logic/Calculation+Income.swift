import Foundation

extension Calculation {
    static func leftEachMonth(
        incomes: [Income], payments: [Payment], on now: Date, currency: Currency, calendar: Calendar = .current
    ) -> Calculation {
        let regular = incomes.filter(\.isRegular)
        let totals = PaymentTotals(payments: payments, on: now, calendar: calendar)
        let left = WhatsLeft(monthlyIncome: regular.reduce(0) { $0 + $1.monthlyAmount }, totals: totals)
        return Calculation(
            title: "Left each month",
            summary: "Your regular income for a month, minus what your payments cost in a month.",
            lines: regular.map { monthlyLine($0, currency) }
                + [Line("Your payments", detail: "Yearly cost ÷ 12", .money(-totals.monthlyCost))],
            results: [Line("Left each month", .money(left.monthly))],
            notes: weeksNotes(for: regular) + [
                "Payments that aren't monthly are turned into a monthly amount, so a yearly bill counts as a twelfth.",
                "One-off money and everyday spending aren't part of this figure.",
            ] + shareNotes(for: payments.active(on: now, calendar: calendar))
        )
    }

    /// Nil until the income has a payday.
    static func leftUntilPayday(
        income: Income, payments: [Payment], from now: Date, currency: Currency, calendar: Calendar = .current
    ) -> Calculation? {
        guard let period = PayPeriod(income: income, on: now, calendar: calendar),
              let left = LeftUntilPayday(income: income, payments: payments, from: now, calendar: calendar)
        else { return nil }
        let day = Date.FormatStyle.dateTime.day().month(.wide)
        let due = payments.due(from: period.lastPayday, to: period.nextPayday, calendar: calendar)
        return Calculation(
            title: "Left until payday",
            summary: "One main pay, minus every payment from your last payday, \(period.lastPayday, format: day), up to the next one, \(period.nextPayday, format: day).",
            lines: [Line("\(income.name)", .money(income.amount))] + lines(for: due, sign: -1, currency: currency),
            results: [Line("Left until payday", .money(left.amount))],
            notes: [
                "Payments that have already left since your last payday are taken off too.",
                "It isn't your bank balance. Everyday spending and other income aren't counted. For those, use \"Will I make it to payday?\" on Home.",
            ] + shareNotes(for: due.map(\.payment))
        )
    }

    static func monthlyPay(_ amount: Decimal, schedule: PaySchedule, currency: Currency) -> Calculation {
        Calculation(
            title: "Monthly equivalent",
            summary: "Spendz works out your pay for a year, then divides it by 12 to get a month.",
            lines: [Line(
                "Pay in a year",
                detail: "\(amount, format: .money(in: currency)) × \(schedule.paydaysPerYear.formatted())",
                .money(amount * schedule.paydaysPerYear)
            )],
            results: [Line("Monthly equivalent", detail: "Pay in a year ÷ 12", .money(schedule.monthlyEquivalent(of: amount)))],
            notes: schedule == .monthly ? [] : [weeksNote]
        )
    }

    /// This month's income by source, and what work pay leaves after the payments.
    static func incomeThisMonth(
        incomes: [Income], breakdown: IncomeBreakdown, on now: Date, currency: Currency, calendar: Calendar = .current
    ) -> Calculation {
        let regular = incomes.filter(\.isRegular)
        let extra = incomes.filter { $0.extra(inMonthOf: now, calendar: calendar) > 0 }
        return Calculation(
            title: "Income this month",
            summary: "Your regular income for a month, plus any one-off money arriving this month.",
            lines: regular.map { monthlyLine($0, currency) }
                + extra.map { Line("\($0.name)", detail: "One-off", .money($0.amount)) },
            results: [Line("This month", .money(breakdown.total))],
            notes: weeksNotes(for: regular) + (breakdown.workPayLeft == nil ? [] : [
                "To see if work pay covers your payments, Spendz takes a month of payments off the regular income tagged Work.",
            ])
        )
    }

    static func shareOfIncome(monthlyIncome: Decimal, monthlyCost: Decimal) -> Calculation {
        let share = monthlyIncome > 0 ? monthlyCost / monthlyIncome : 1
        return Calculation(
            title: "Already spoken for",
            summary: "What your payments cost in a month, divided by your regular income for a month.",
            lines: [
                Line("Your payments", .money(monthlyCost)),
                Line("Your regular income", .money(monthlyIncome)),
            ],
            results: [Line(
                "Goes on payments", detail: "Payments ÷ income", .share(share.doubleValue)
            )],
            notes: ["One-off money isn't counted, because you can't rely on it every month."]
        )
    }

    static func lowestPoint(_ forecast: PaydayForecast, currency: Currency) -> Calculation {
        Calculation(
            title: "Lowest point",
            summary: "Spendz starts with your balance and goes through each day until payday. This is what happens up to the day with the least money.",
            lines: lines(for: forecast, upTo: forecast.lowest, currency: currency),
            results: [Line(
                "Lowest point", detail: "\(forecast.lowest.date, format: .dateTime.day().month(.wide))",
                .money(forecast.lowest.balance)
            )],
            notes: [
                "Everyday spending is spread evenly, so each day takes off the same amount.",
                "Other income is added on the day it arrives. Money arriving today counts as already in your balance.",
            ] + shareNotes(for: forecast.payments(upTo: forecast.lowest).map(\.payment))
        )
    }

    /// What one account is short of, on the day a payment needs the most.
    static func shortfall(_ shortfall: AccountShortfall, currency: Currency) -> Calculation {
        let lowest = shortfall.lowest
        return Calculation(
            title: "Short before payday",
            summary: "Spendz follows \(shortfall.account.name) by itself, starting with its estimated balance. This is what happens up to the day a payment leaves it the shortest.",
            lines: lines(for: shortfall.forecast, upTo: lowest, currency: currency),
            results: [Line(
                "Left in \(shortfall.account.name)", detail: "\(lowest.date, format: .dateTime.day().month(.wide))",
                .money(lowest.balance)
            )],
            notes: [
                "Only payments, income and everyday spending that use this account are counted.",
                "An account is only suggested if it can lend the whole amount and still cover its own costs until payday.",
                "An overdraft isn't counted as money you have. Spendz never moves money, so do that in your bank's app.",
            ] + shareNotes(for: shortfall.forecast.payments(upTo: lowest).map(\.payment))
        )
    }

    static func safeToSpend(_ safe: SafeToSpend, currency: Currency) -> Calculation {
        let day = Date.FormatStyle.dateTime.day().month(.wide)
        return Calculation(
            title: "Safe to spend",
            summary: "What's in your current accounts today, minus every payment due before your next payday, \(safe.nextPayday, format: day).",
            lines: safe.balances.map { Line("\($0.account.name)", detail: "Estimated balance", .money($0.amount)) }
                + lines(for: safe.payments, sign: -1, currency: currency),
            results: [Line("Safe to spend", .money(safe.amount))],
            notes: [
                "Everyday spending isn't taken off, so things like food come out of this amount.",
                "Money arriving before payday isn't added until it's there.",
                "Savings accounts, and payments that leave from them, aren't counted.",
                "A payment is taken off even if you haven't chosen its account, or that account has no balance here.",
            ] + shareNotes(for: safe.payments.map(\.payment))
        )
    }

    /// From the starting balance to the end of a day.
    private static func lines(
        for forecast: PaydayForecast, upTo day: PaydayForecast.Day, currency: Currency
    ) -> [Line] {
        let days = forecast.days.prefix { $0.date <= day.date }
        let moneyIn = days.reduce(0) { $0 + $1.moneyIn }
        let due = forecast.payments(upTo: day)
        // What is left over once the rest is known, so that rounding a day's spending can't stop the lines adding up.
        let spending = forecast.startBalance + moneyIn - due.totalCost - day.balance
        var lines = [Line("Balance today", .money(forecast.startBalance))]
            + self.lines(for: due, sign: -1, currency: currency)
        if moneyIn > 0 { lines.append(Line("Money in", .money(moneyIn))) }
        if spending > 0 {
            lines.append(Line("Everyday spending", detail: "^[\(days.count) day](inflect: true)", .money(-spending)))
        }
        return lines
    }

    static func balance(_ estimate: BalanceEstimate, currency: Currency) -> Calculation {
        let day = Date.FormatStyle.dateTime.day().month(.wide)
        var lines = [Line("Your last balance", detail: "\(estimate.updatedOn, format: day)", .money(estimate.startBalance))]
        lines += estimate.moneyIn.map { income, count in
            Line(
                "\(income.name)",
                detail: count == 1 ? nil : "\(income.amount, format: .money(in: currency)) × \(count)",
                .money(income.amount * Decimal(count))
            )
        }
        lines += self.lines(for: estimate.payments, sign: -1, currency: currency)
        if estimate.spending > 0 {
            lines.append(Line(
                "Everyday spending", detail: "^[\(estimate.daysSinceUpdate) day](inflect: true)", .money(-estimate.spending)
            ))
        }
        return Calculation(
            title: "Estimated balance",
            summary: "Spendz can't see your bank. It starts with the last balance you gave, then adds the income and takes off the payments and everyday spending since then.",
            lines: lines,
            results: [Line("Estimate for today", .money(estimate.amount))],
            notes: [
                "Only payments, income and everyday spending that use this account are counted.",
                "Money you move between accounts isn't counted. Update the balance after you move some.",
            ] + shareNotes(for: estimate.payments.map(\.payment))
        )
    }

    private static func monthlyLine(_ income: Income, _ currency: Currency) -> Line {
        Line(
            "\(income.name)",
            detail: income.schedule == .monthly ? nil
                : "\(income.amount, format: .money(in: currency)) × \(income.schedule.paydaysPerYear.formatted()) ÷ 12",
            .money(income.monthlyAmount)
        )
    }

    private static func weeksNotes(for incomes: [Income]) -> [LocalizedStringResource] {
        incomes.contains { $0.schedule != .monthly } ? [weeksNote] : []
    }
}
