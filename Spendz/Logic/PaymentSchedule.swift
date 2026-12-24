import Foundation

/// The dates a payment falls on, repeating from its first date at its frequency until its last, if it has one.
struct PaymentSchedule {
    let firstDate: Date
    let frequency: PaymentFrequency
    var lastDate: Date? = nil
    var calendar = Calendar.current

    /// Every payment day from `start` up to, but not including, `end`. Nothing falls before the first date,
    /// unless `includingEarlier` carries the pattern back past it.
    func dates(from start: Date, to end: Date, includingEarlier: Bool = false) -> [Date] {
        let firstDay = calendar.startOfDay(for: firstDate)
        let step = frequency.step
        let elapsed = calendar.dateComponents([step.unit], from: firstDay, to: start).value(for: step.unit) ?? 0
        var index = includingEarlier ? elapsed / step.count - 1 : max(0, elapsed / step.count)
        var dates: [Date] = []

        // Counts from the first day each time, so the 31st returns to the 31st after a shorter month.
        while let date = calendar.date(byAdding: step.unit, value: index * step.count, to: firstDay),
              date < end, isBeforeStopping(date) {
            if date >= start { dates.append(date) }
            index += 1
        }
        return dates
    }

    /// The first payment day on or after `now`'s day. Nil when there are none left.
    func nextDate(from now: Date) -> Date? {
        let today = calendar.startOfDay(for: now)
        let firstDay = calendar.startOfDay(for: firstDate)
        // Long enough to always reach a yearly payment's next date.
        guard firstDay < today, let end = calendar.date(byAdding: .month, value: 13, to: today) else {
            return isBeforeStopping(firstDay) ? firstDay : nil
        }
        return dates(from: today, to: end).first
    }

    /// The last date itself still counts.
    private func isBeforeStopping(_ day: Date) -> Bool {
        guard let lastDate else { return true }
        return day <= calendar.startOfDay(for: lastDate)
    }
}

private extension PaymentFrequency {
    var step: (unit: Calendar.Component, count: Int) {
        switch self {
        case .weekly: (.day, 7)
        case .fortnightly: (.day, 14)
        case .monthly: (.month, 1)
        case .quarterly: (.month, 3)
        case .yearly: (.year, 1)
        }
    }
}
