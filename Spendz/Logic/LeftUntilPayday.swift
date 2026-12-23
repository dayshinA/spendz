import Foundation

/// What remains of the latest pay after every payment due from the last payday until the next.
struct LeftUntilPayday {
    let nextPayday: Date
    /// Negative when the payments are higher than the pay.
    let amount: Decimal

    /// Nil until the income has a payday.
    init?(income: Income, payments: [Payment], from now: Date, calendar: Calendar = .current) {
        guard let period = PayPeriod(income: income, on: now, calendar: calendar) else { return nil }
        nextPayday = period.nextPayday
        amount = payments.reduce(income.amount) { left, payment in
            // Keeps what a cancelled or ended payment already took since the last payday.
            let dates = payment.schedule(calendar: calendar).dates(from: period.lastPayday, to: period.nextPayday)
            return left - payment.ownCost * Decimal(dates.count)
        }
    }
}
