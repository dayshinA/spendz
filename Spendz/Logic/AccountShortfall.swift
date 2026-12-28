import Foundation

/// An account that won't cover its own payments before the next main payday.
struct AccountShortfall: Identifiable {
    let account: Account
    let forecast: PaydayForecast
    /// The first day a payment takes the account below zero.
    let first: PaydayForecast.Day
    /// The day a payment leaves it the furthest below zero.
    let lowest: PaydayForecast.Day
    /// An account that can spare the whole amount. Spendz only suggests the move.
    fileprivate(set) var cover: Account?

    var id: UUID { account.id }

    /// What the first payment is short of.
    var firstAmount: Decimal { -first.balance }
    /// What it takes to cover every payment until payday.
    var amount: Decimal { -lowest.balance }

    /// Nil when every payment is covered, even if everyday spending empties the account after the last one.
    fileprivate init?(account: Account, forecast: PaydayForecast) {
        let short = forecast.days.filter { !$0.payments.isEmpty && $0.balance < 0 }
        guard let first = short.first, let lowest = short.min(by: { $0.balance < $1.balance }) else { return nil }
        self.account = account
        self.forecast = forecast
        self.first = first
        self.lowest = lowest
    }
}

extension AccountBalances {
    /// The accounts that will run short, soonest first. Empty without a main payday.
    func shortfalls(until mainPay: Income?, from now: Date, calendar: Calendar = .current) -> [AccountShortfall] {
        guard let mainPay else { return [] }
        let forecasts = items.compactMap { item in
            PaydayForecast(item, until: mainPay, from: now, calendar: calendar).map { (account: item.account, forecast: $0) }
        }
        // What each account can lend today and still have enough on every day until payday.
        var spare = Dictionary(uniqueKeysWithValues: forecasts.map { ($0.account.id, $0.forecast.lowest.balance) })

        return forecasts
            .compactMap { AccountShortfall(account: $0.account, forecast: $0.forecast) }
            .sorted { ($0.first.date, $0.account.name) < ($1.first.date, $1.account.name) }
            .map { shortfall in
                let able = forecasts.map(\.account).filter {
                    $0.id != shortfall.id && spare[$0.id, default: 0] >= shortfall.amount
                }
                // Savings are only touched when no current account can help.
                let current = able.filter { $0.kind == .current }
                let cover = (current.isEmpty ? able : current)
                    .max { spare[$0.id, default: 0] < spare[$1.id, default: 0] }
                if let cover { spare[cover.id, default: 0] -= shortfall.amount }
                var result = shortfall
                result.cover = cover
                return result
            }
    }
}
