import Foundation

/// What the home screen widgets show on one day. Plain values, as a widget is drawn long after its data was read.
struct WidgetSummary {
    /// One payment on one date.
    struct Due: Identifiable {
        let id: UpcomingPayments.Item.ID
        let name: String
        let category: PaymentCategory
        let cost: Decimal
    }

    /// The first account that won't cover its own payments.
    struct Short {
        let accountName: String
        let amount: Decimal
        let date: Date
    }

    struct Safe {
        let amount: Decimal
        let nextPayday: Date
    }

    let currency: Currency
    /// Nil without a regular income.
    let whatsLeft: WhatsLeft?
    /// Nil until the main pay has a payday.
    let untilPayday: LeftUntilPayday?
    let hasBalance: Bool
    /// Nil until a current account has a balance and the main pay a payday.
    let safeToSpend: Safe?
    let short: Short?
    /// Everything due in the next 30 days, soonest first.
    let due: [Due]
}

extension WidgetSummary {
    /// How far ahead the payments go. Not to the end of the month, which would leave the widget empty on its last days.
    static let daysAhead = 30

    var dueTotal: Decimal { due.reduce(0) { $0 + $1.cost } }

    init(
        profile: Profile, accounts: [Account], incomes: [Income], payments: [Payment],
        on now: Date, calendar: Calendar = .current
    ) {
        let balances = AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments, everydaySpending: profile.everydaySpending,
            spendingFrom: profile.everydaySpendingFrom, on: now, calendar: calendar
        )
        let today = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: Self.daysAhead, to: today) ?? today

        currency = profile.currency
        whatsLeft = IncomeTotals(incomes: incomes, on: now, calendar: calendar).monthly.map {
            WhatsLeft(monthlyIncome: $0, totals: PaymentTotals(payments: payments, on: now, calendar: calendar))
        }
        untilPayday = incomes.mainPay.flatMap {
            LeftUntilPayday(income: $0, payments: payments, from: now, calendar: calendar)
        }
        hasBalance = balances.total != nil
        safeToSpend = SafeToSpend(
            balances: balances, incomes: incomes, payments: payments, from: now, calendar: calendar
        ).map { Safe(amount: $0.amount, nextPayday: $0.nextPayday) }
        short = balances.shortfalls(until: incomes.mainPay, from: now, calendar: calendar).first.map {
            Short(accountName: $0.account.name, amount: $0.firstAmount, date: $0.first.date)
        }
        due = payments.active(on: now, calendar: calendar)
            .due(from: today, to: end, calendar: calendar)
            .soonestFirst()
            .map { Due(id: $0.id, name: $0.payment.name, category: $0.payment.category, cost: $0.payment.ownCost) }
    }
}
