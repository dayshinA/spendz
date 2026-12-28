import Foundation

/// Today's balance carried forward day by day until the next main payday.
struct PaydayForecast {
    struct Day: Identifiable {
        let date: Date
        let payments: [UpcomingPayments.Item]
        /// Other income that arrives on the day.
        let moneyIn: Decimal
        /// At the end of the day.
        let balance: Decimal

        var id: Date { date }
    }

    /// The balance it starts from.
    let startBalance: Decimal
    /// From today to the day before payday.
    let days: [Day]
    let nextPayday: Date
    /// The first day with the smallest balance.
    let lowest: Day
    /// The first day that ends below zero. Nil when the money lasts.
    let firstShort: Day?

    /// How much more the user needs to make it to payday. Zero when the money lasts.
    var shortfall: Decimal { max(-lowest.balance, 0) }

    /// Everything that leaves from today to the end of a day.
    func payments(upTo day: Day) -> [UpcomingPayments.Item] {
        days.prefix { $0.date <= day.date }.flatMap(\.payments)
    }

    /// Nil until the main pay has a payday. Payments due today count unless `todayHasLeft`,
    /// or unless they are in `leftToday`, by id.
    init?(
        balance: Decimal,
        incomes: [Income],
        payments: [Payment],
        everydaySpending: Decimal?,
        todayHasLeft: Bool = false,
        leftToday: Set<UUID> = [],
        from now: Date,
        calendar: Calendar = .current
    ) {
        guard let mainPay = incomes.mainPay,
              let period = PayPeriod(income: mainPay, on: now, calendar: calendar)
        else { return nil }
        let today = calendar.startOfDay(for: now)
        let payday = period.nextPayday
        nextPayday = payday
        startBalance = balance

        // Spread over the whole pay period, so it matches what the calculator takes off.
        let periodLength = calendar.dateComponents([.day], from: period.lastPayday, to: payday).day ?? 1
        let dailySpending = mainPay.schedule.perPay(ofMonthly: everydaySpending ?? 0) / Decimal(max(periodLength, 1))

        let items = payments.active(on: now, calendar: calendar)
            .due(from: today, to: payday, calendar: calendar)
            .filter { $0.date > today || !(todayHasLeft || leftToday.contains($0.payment.id)) }
            .sorted { $0.payment.name < $1.payment.name }
        let due = Dictionary(grouping: items, by: \.date)

        var arriving: [Date: Decimal] = [:]
        for income in incomes where income.id != mainPay.id {
            for date in income.arrivals(after: today, before: payday, calendar: calendar) {
                arriving[date, default: 0] += income.amount
            }
        }

        var left = balance
        var days: [Day] = []
        var date = today
        while date < payday {
            let payments = due[date] ?? []
            let moneyIn = arriving[date] ?? 0
            left += moneyIn - dailySpending - payments.totalCost
            days.append(Day(
                date: date, payments: payments, moneyIn: moneyIn, balance: left.rounded(scale: 2, .plain)
            ))
            guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = next
        }
        guard let lowest = days.min(by: { $0.balance < $1.balance }) else { return nil }
        self.days = days
        self.lowest = lowest
        firstShort = days.first { $0.balance < 0 }
    }
}

extension Income {
    /// The days it arrives between two days, without either. None for a regular income with no payday set.
    func arrivals(after start: Date, before end: Date, calendar: Calendar) -> [Date] {
        if let receivedOn {
            let day = calendar.startOfDay(for: receivedOn)
            return day > start && day < end ? [day] : []
        }
        var days: [Date] = []
        var day = start
        while let next = PayPeriod(income: self, on: day, calendar: calendar)?.nextPayday, next < end {
            days.append(next)
            day = next
        }
        return days
    }
}
