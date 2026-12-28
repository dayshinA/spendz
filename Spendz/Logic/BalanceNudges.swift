import Foundation

/// When to ask the user to check their balances: before bills, on payday and after a while without an update.
/// Never more than two in any seven days, and none while the balances are fresh.
struct BalanceNudges: Equatable {
    struct Bill: Equatable {
        let name: String
        let cost: Decimal
        /// Nil when no account is chosen and Spendz can't tell which it is.
        let accountName: String?
        let dueDate: Date
    }

    enum Kind: Equatable {
        /// Bills due two or three days later, soonest first.
        case bills([Bill])
        case payday(amount: Decimal)
        case quiet(daysSinceUpdate: Int)
    }

    struct Item: Equatable {
        let kind: Kind
        let sendAt: Date

        /// There is never more than one a day.
        var id: String { "balances-\(Int(sendAt.timeIntervalSince1970))" }
    }

    static let weeklyLimit = 2
    /// Stops asking somebody who hasn't opened the app for this long.
    private static let daysAhead = 35
    private static let daysBeforeBill = 2
    private static let quietDays = 10
    /// How many days a balance counts as recently updated, and how far a quiet nudge stays from any other.
    private static let freshDays = 3
    /// Away from the payment reminders, which come at nine in the morning.
    private static let hour = 18

    let items: [Item]

    static let none = BalanceNudges(items: [])

    private init(items: [Item]) {
        self.items = items
    }

    /// Empty until a current account has a balance. `sent` are the times of earlier nudges.
    init(
        accounts: [Account],
        incomes: [Income],
        payments: [Payment],
        sent: [Date],
        from now: Date,
        calendar: Calendar = .current
    ) {
        let today = calendar.startOfDay(for: now)
        guard let oldestUpdate = accounts.filter({ $0.kind == .current }).compactMap(\.balanceUpdatedOn).min(),
              let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              let end = calendar.date(byAdding: .day, value: Self.daysAhead, to: today)
        else {
            items = []
            return
        }
        var plan = Plan(now: now, sentDays: Self.recent(sent, on: now, calendar: calendar), calendar: calendar)

        // Paydays go first, so the weekly limit never drops one for a bill.
        if let mainPay = incomes.mainPay {
            for payday in mainPay.arrivals(after: yesterday, before: end, calendar: calendar)
            where !plan.isFresh(oldestUpdate, on: payday) {
                plan.add(.payday(amount: mainPay.amount), on: payday)
            }
        }

        let only = accounts.onlyCurrentAccount
        var groups: [(day: Date, bills: [Bill])] = []
        let due = payments.active(on: now, calendar: calendar)
            // A card's payments don't leave a balance on the day.
            .filter { $0.paidFrom?.kind != .card }
            .due(from: today, to: end, calendar: calendar)
            .soonestFirst()
        for item in due {
            let account = item.payment.paidFrom ?? only
            guard let day = calendar.date(byAdding: .day, value: -Self.daysBeforeBill, to: item.date),
                  !plan.isFresh(account?.balanceUpdatedOn ?? oldestUpdate, on: day),
                  !plan.covers(item.date)
            else { continue }
            let bill = Bill(
                name: item.payment.name, cost: item.payment.ownCost, accountName: account?.name, dueDate: item.date
            )
            if let last = groups.last, plan.days(from: last.day, to: item.date) <= Self.daysBeforeBill + 1 {
                groups[groups.count - 1].bills.append(bill)
            } else {
                groups.append((day, [bill]))
            }
        }
        // The dearest go first, so the weekly limit drops the smallest.
        let costs = groups.map { group in (group: group, cost: group.bills.reduce(0) { $0 + $1.cost }) }
        for (group, _) in costs.sorted(by: { ($1.cost, $0.group.day) < ($0.cost, $1.group.day) }) {
            plan.add(.bills(group.bills), on: group.day)
        }

        let updated = calendar.startOfDay(for: oldestUpdate)
        let elapsed = max(plan.days(from: updated, to: today), 0)
        for count in stride(from: Self.quietDays, through: elapsed + Self.daysAhead, by: Self.quietDays) {
            guard let day = calendar.date(byAdding: .day, value: count, to: updated), !plan.hasNudge(near: day) else {
                continue
            }
            plan.add(.quiet(daysSinceUpdate: count), on: day)
        }
        items = plan.items.sorted { $0.sendAt < $1.sendAt }
    }

    /// The nudges from the past week, which still count towards the limit. Leaves out any planned for later.
    static func recent(_ sent: [Date], on now: Date, calendar: Calendar = .current) -> [Date] {
        guard let weekAgo = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: now)) else { return [] }
        return sent.filter { $0 > weekAgo && $0 <= now }
    }

    /// The days taken so far, and whether another fits.
    private struct Plan {
        let now: Date
        let calendar: Calendar
        private(set) var items: [Item] = []
        private var taken: [Date]

        init(now: Date, sentDays: [Date], calendar: Calendar) {
            self.now = now
            self.calendar = calendar
            taken = sentDays.map { calendar.startOfDay(for: $0) }
        }

        /// Does nothing when the time has passed, the day has one already or the week is full.
        mutating func add(_ kind: Kind, on day: Date) {
            guard let sendAt = calendar.date(bySettingHour: BalanceNudges.hour, minute: 0, second: 0, of: day),
                  sendAt > now, !taken.contains(day)
            else { return }
            let all = (taken + [day]).sorted()
            let isOverLimit = zip(all, all.dropFirst(BalanceNudges.weeklyLimit)).contains { days(from: $0, to: $1) < 7 }
            guard !isOverLimit else { return }
            taken.append(day)
            items.append(Item(kind: kind, sendAt: sendAt))
        }

        func isFresh(_ update: Date, on day: Date) -> Bool {
            days(from: calendar.startOfDay(for: update), to: day) < BalanceNudges.freshDays
        }

        /// Whether another nudge already comes two or three days before a bill.
        func covers(_ dueDate: Date) -> Bool {
            taken.contains { (daysBeforeBill...daysBeforeBill + 1).contains(days(from: $0, to: dueDate)) }
        }

        func hasNudge(near day: Date) -> Bool {
            taken.contains { abs(days(from: $0, to: day)) < BalanceNudges.freshDays }
        }

        func days(from start: Date, to end: Date) -> Int {
            calendar.dateComponents([.day], from: start, to: end).day ?? 0
        }
    }
}
