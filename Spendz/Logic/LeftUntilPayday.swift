import Foundation

/// What remains of the latest pay after every payment due from the last payday until the next.
struct LeftUntilPayday {
    let nextPayday: Date
    /// Negative when the payments are higher than the pay.
    let amount: Decimal
}

extension LeftUntilPayday {
    /// Nil until the income has a payday.
    init?(income: Income, payments: [Payment], from now: Date, calendar: Calendar = .current) {
        guard let period = PayPeriod(income: income, on: now, calendar: calendar) else { return nil }
        nextPayday = period.nextPayday
        // Not only the active ones, as a cancelled or ended payment may have left since the last payday.
        let due = payments.due(from: period.lastPayday, to: period.nextPayday, calendar: calendar)
        amount = income.amount - due.totalCost
    }
}
