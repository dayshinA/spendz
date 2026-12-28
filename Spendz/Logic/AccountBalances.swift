import Foundation

/// Today's estimate for each current and savings account, and what the current ones hold together.
struct AccountBalances {
    struct Item: Identifiable {
        let account: Account
        /// The payments that leave from it, the incomes that arrive in it and the everyday spending it covers.
        let payments: [Payment]
        let incomes: [Income]
        let monthlySpending: Decimal
        /// Nil until the user gives a balance.
        let estimate: BalanceEstimate?

        var id: UUID { account.id }

        /// The payments whose cost is already off the estimate if they are due today, by id.
        var leftToday: [UUID] { estimate?.isAfterTodaysPayments == true ? payments.map(\.id) : [] }
    }

    /// Every account but cards, in the order given.
    let items: [Item]
    /// Active payments with no account, which no estimate can take off.
    let paymentsWithoutAccount: Int
    /// Incomes with no account, which no estimate can add.
    let incomesWithoutAccount: [Income]
    /// Regular incomes Spendz can't date, so no estimate can add them either.
    let incomesWithoutPayday: [Income]
    let isSpendingWithoutAccount: Bool

    /// The current accounts that have a balance.
    var counted: [BalanceEstimate] {
        items.compactMap(\.estimate).filter { $0.account.kind == .current }
    }

    /// What the current accounts hold together. Nil when none has a balance.
    var total: Decimal? {
        counted.isEmpty ? nil : counted.reduce(0) { $0 + $1.amount }
    }

    /// The longest any of the counted balances has gone without an update.
    var daysSinceUpdate: Int { counted.map(\.daysSinceUpdate).max() ?? 0 }

    init(
        accounts: [Account],
        incomes: [Income],
        payments: [Payment],
        everydaySpending: Decimal?,
        spendingFrom: Account?,
        on now: Date,
        calendar: Calendar = .current
    ) {
        let only = accounts.onlyCurrentAccount
        let spendingAccount = spendingFrom ?? only
        items = accounts.filter { $0.kind != .card }.map { account in
            let payments = payments.leaving(account, among: accounts)
            let incomes = incomes.filter { ($0.paidInto ?? only)?.id == account.id }
            let monthlySpending = spendingAccount?.id == account.id ? everydaySpending ?? 0 : 0
            return Item(
                account: account, payments: payments, incomes: incomes, monthlySpending: monthlySpending,
                estimate: BalanceEstimate(
                    account: account, payments: payments, incomes: incomes, monthlySpending: monthlySpending,
                    on: now, calendar: calendar
                )
            )
        }

        let oldest = items.compactMap { $0.estimate?.updatedOn }.min()
        paymentsWithoutAccount = only == nil
            ? payments.active(on: now, calendar: calendar).count { $0.paidFrom == nil } : 0
        incomesWithoutAccount = only != nil ? [] : incomes.filter { income in
            guard income.paidInto == nil else { return false }
            guard let receivedOn = income.receivedOn else { return true }
            // One-off money from before the balances is already in them.
            return oldest.map { calendar.startOfDay(for: receivedOn) > $0 } ?? false
        }
        incomesWithoutPayday = incomes.filter {
            $0.isRegular && PayPeriod(income: $0, on: now, calendar: calendar) == nil
        }
        isSpendingWithoutAccount = (everydaySpending ?? 0) > 0 && spendingAccount == nil
    }
}

extension [Account] {
    /// The one current account of a user with no other current account or card.
    /// Anything with no account chosen counts as this one's.
    var onlyCurrentAccount: Account? {
        let everyday = filter { $0.kind != .savings }
        return everyday.count == 1 && everyday.first?.kind == .current ? everyday.first : nil
    }
}

extension [Payment] {
    /// The payments that leave from an account.
    func leaving(_ account: Account, among accounts: [Account]) -> [Payment] {
        let only = accounts.onlyCurrentAccount
        return filter { ($0.paidFrom ?? only)?.id == account.id }
    }
}

extension PaydayForecast {
    /// Starts from the current accounts' estimates. Nil when none has a balance, or without a main payday.
    /// Money going in and out of savings accounts is left out, as their balances are.
    init?(
        balances: AccountBalances,
        incomes: [Income],
        payments: [Payment],
        everydaySpending: Decimal?,
        from now: Date,
        calendar: Calendar = .current
    ) {
        guard let total = balances.total else { return nil }
        let mainPay = incomes.mainPay
        self.init(
            balance: total,
            // The main pay stays, as it sets the payday.
            incomes: incomes.filter { $0.id == mainPay?.id || $0.paidInto?.kind != .savings },
            payments: payments.filter { $0.paidFrom?.kind != .savings },
            everydaySpending: everydaySpending,
            leftToday: Set(balances.items.filter { $0.account.kind == .current }.flatMap(\.leftToday)),
            from: now, calendar: calendar
        )
    }

    /// Follows one account by itself. Nil when it has no balance, or without a payday.
    init?(_ item: AccountBalances.Item, until mainPay: Income, from now: Date, calendar: Calendar = .current) {
        guard let estimate = item.estimate else { return nil }
        self.init(
            balance: estimate.amount,
            // The main pay sets the payday, whichever account it arrives in.
            incomes: [mainPay] + item.incomes.filter { $0.id != mainPay.id },
            payments: item.payments, everydaySpending: item.monthlySpending, leftToday: Set(item.leftToday),
            from: now, calendar: calendar
        )
    }
}
