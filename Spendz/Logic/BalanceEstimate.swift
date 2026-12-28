import Foundation

/// What an account should hold today, worked out from the last balance the user gave.
struct BalanceEstimate {
    let account: Account
    /// The last balance the user gave, and its day.
    let startBalance: Decimal
    let updatedOn: Date
    let daysSinceUpdate: Int
    /// What has left since. A balance given today still has today's payments to come, unless the user said otherwise.
    let payments: [UpcomingPayments.Item]
    /// Each income that has arrived since, with how many times.
    let moneyIn: [(income: Income, count: Int)]
    /// Everyday spending from the day of the update until yesterday, as today's is still to come.
    let spending: Decimal
    let amount: Decimal
    /// Whether payments due today are already taken off.
    let isAfterTodaysPayments: Bool

    /// Nil without a balance, or for a card. `payments` and `incomes` are the account's own.
    init?(
        account: Account,
        payments: [Payment],
        incomes: [Income],
        monthlySpending: Decimal,
        on now: Date,
        calendar: Calendar = .current
    ) {
        guard account.kind != .card, let balance = account.balance, let updated = account.balanceUpdatedOn else {
            return nil
        }
        let today = calendar.startOfDay(for: now)
        let start = calendar.startOfDay(for: updated)
        let days = max(calendar.dateComponents([.day], from: start, to: today).day ?? 0, 0)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today),
              let dayAfterStart = calendar.date(byAdding: .day, value: 1, to: start)
        else { return nil }

        self.account = account
        startBalance = balance
        updatedOn = start
        daysSinceUpdate = days
        isAfterTodaysPayments = days > 0 || account.balanceIsAfterPayments

        // Not only the active ones, as a cancelled or ended payment may have left since the update.
        self.payments = days == 0 ? [] : payments
            .due(from: account.balanceIsAfterPayments ? dayAfterStart : start, to: tomorrow, calendar: calendar)
            .soonestFirst()
        // Money that arrived on the day of the update is already in the balance.
        moneyIn = incomes
            .map { (income: $0, count: $0.arrivals(after: start, before: tomorrow, calendar: calendar).count) }
            .filter { $0.count > 0 }
        spending = (monthlySpending * 12 / 365 * Decimal(days)).rounded(scale: 2, .plain)
        amount = balance + moneyIn.reduce(0) { $0 + $1.income.amount * Decimal($1.count) }
            - self.payments.totalCost - spending
    }
}
