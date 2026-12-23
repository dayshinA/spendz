import Foundation

/// The time from the last payday until the next. On payday itself, a new period has started.
struct PayPeriod {
    let lastPayday: Date
    /// Always after today.
    let nextPayday: Date

    /// Nil until the income has a payday.
    init?(income: Income, on now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let paydays: [Date]
        if let interval = income.schedule.daysBetweenPaydays {
            guard let knownPayday = income.knownPayday else { return nil }
            paydays = Self.paydays(every: interval, from: knownPayday, around: today, calendar: calendar)
        } else {
            guard let day = income.paydayOfMonth else { return nil }
            paydays = Self.paydays(onDay: day, around: today, calendar: calendar)
        }
        guard let last = paydays.last(where: { $0 <= today }),
              let next = paydays.first(where: { $0 > today })
        else { return nil }
        lastPayday = last
        nextPayday = next
    }

    /// The paydays either side of today. The known one can be in the past or the future.
    private static func paydays(
        every interval: Int, from knownPayday: Date, around today: Date, calendar: Calendar
    ) -> [Date] {
        let known = calendar.startOfDay(for: knownPayday)
        let elapsed = calendar.dateComponents([.day], from: known, to: today).day ?? 0
        let periods = Int((Double(elapsed) / Double(interval)).rounded(.down))
        return [periods, periods + 1].compactMap {
            calendar.date(byAdding: .day, value: $0 * interval, to: known)
        }
    }

    /// Last month's, this month's and next month's. A day past the end of a month falls on its last day.
    private static func paydays(onDay day: Int, around today: Date, calendar: Calendar) -> [Date] {
        (-1...1).compactMap { offset in
            guard let sameDay = calendar.date(byAdding: .month, value: offset, to: today),
                  let month = calendar.dateInterval(of: .month, for: sameDay),
                  let days = calendar.range(of: .day, in: .month, for: sameDay)
            else { return nil }
            return calendar.date(byAdding: .day, value: min(day, days.count) - 1, to: month.start)
        }
    }
}
