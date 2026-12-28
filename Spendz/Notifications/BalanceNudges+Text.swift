import Foundation

/// What a balance notification says. Amounts are left out unless the user asked for them, as anyone can see a lock screen.
extension BalanceNudges.Item {
    var title: String {
        switch kind {
        case .bills: String(localized: "Check your balance")
        case .payday: String(localized: "It's payday")
        case .quiet: String(localized: "Are your balances still right?")
        }
    }

    func body(showsAmounts: Bool, currency: Currency) -> String {
        switch kind {
        case .bills(let bills):
            return Self.body(for: bills, showsAmounts: showsAmounts, currency: currency)
        case .payday(let amount):
            if showsAmounts {
                return String(localized: "Has your \(amount.formatted(.money(in: currency))) arrived? Update your balances and see what's safe to spend.")
            }
            return String(localized: "Has your pay arrived? Update your balances and see what's safe to spend.")
        case .quiet(let days):
            return String(localized: "It's been \(days) days since you checked them all. Update them and see where you stand.")
        }
    }

    private static func body(for bills: [BalanceNudges.Bill], showsAmounts: Bool, currency: Currency) -> String {
        // Two names fit on a lock screen.
        var names = bills.prefix(2).map(\.name)
        if bills.count > 2 { names.append(String(localized: "\(bills.count - 2) more")) }
        var what = names.formatted(.list(type: .and))
        if showsAmounts {
            what += " (\(bills.reduce(0) { $0 + $1.cost }.formatted(.money(in: currency))))"
        }
        let days = [bills.first, bills.last].compactMap { $0?.dueDate.formatted(.dateTime.weekday(.wide)) }
        let when = days.first == days.last ? days.first ?? "" : days.formatted(.list(type: .and))
        let accounts = Set(bills.map(\.accountName))
        let account = accounts.count == 1 ? accounts.first ?? nil : nil

        return switch (bills.count == 1, account) {
        case (true, let account?): String(localized: "\(what) leaves \(account) on \(when). Is there enough in there?")
        case (true, nil): String(localized: "\(what) leaves on \(when). Is there enough for it?")
        case (false, let account?): String(localized: "\(what) leave \(account) on \(when). Is there enough in there?")
        case (false, nil): String(localized: "\(what) leave on \(when). Is there enough for them?")
        }
    }
}
