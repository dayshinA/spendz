import Foundation

/// What the current accounts hold once everything due before the next main payday is taken off.
struct SafeToSpend {
    /// The current accounts that have a balance.
    let balances: [BalanceEstimate]
    /// Due before payday and not yet off a balance. Leaves out the ones paid from savings.
    let payments: [UpcomingPayments.Item]
    let nextPayday: Date
    let daysSinceUpdate: Int
    /// Negative when the payments need more than the accounts hold.
    let amount: Decimal

    /// Nil when no current account has a balance, or without a main payday.
    init?(
        balances: AccountBalances, incomes: [Income], payments: [Payment], from now: Date, calendar: Calendar = .current
    ) {
        // The same payments as the payday check, without the everyday spending this money is for.
        guard let forecast = PaydayForecast(
            balances: balances, incomes: incomes, payments: payments, everydaySpending: nil,
            from: now, calendar: calendar
        ) else { return nil }
        self.balances = balances.counted
        self.payments = forecast.days.flatMap(\.payments)
        nextPayday = forecast.nextPayday
        daysSinceUpdate = balances.daysSinceUpdate
        amount = forecast.startBalance - self.payments.totalCost
    }
}
