import Foundation

/// What remains of this month's pay after every payment due from the last payday until the next.
struct LeftUntilPayday {
    /// The next payday, always after today. On payday itself, a new pay period has started.
    let nextPayday: Date
    /// Negative when the payments are higher than the income.
    let amount: Decimal

    /// A `paydayOfMonth` past the end of a shorter month falls on that month's last day.
    init?(
        monthlyIncome: Decimal,
        paydayOfMonth: Int,
        payments: [Payment],
        from now: Date,
        calendar: Calendar = .current
    ) {
        let today = calendar.startOfDay(for: now)
        let paydays = (-1...1).compactMap { offset -> Date? in
            guard let sameDay = calendar.date(byAdding: .month, value: offset, to: today),
                  let month = calendar.dateInterval(of: .month, for: sameDay),
                  let days = calendar.range(of: .day, in: .month, for: sameDay)
            else { return nil }
            return calendar.date(byAdding: .day, value: min(paydayOfMonth, days.count) - 1, to: month.start)
        }
        guard let last = paydays.last(where: { $0 <= today }),
              let next = paydays.first(where: { $0 > today })
        else { return nil }

        nextPayday = next
        amount = payments.reduce(monthlyIncome) { left, payment in
            let dates = PaymentSchedule(
                firstDate: payment.paymentDate,
                frequency: payment.frequency,
                calendar: calendar
            ).dates(from: last, to: next)
            return left - payment.amount * Decimal(dates.count)
        }
    }
}
