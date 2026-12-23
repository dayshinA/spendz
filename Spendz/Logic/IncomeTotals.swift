import Foundation

/// What every income adds up to. One-off money stays out of the monthly figure.
struct IncomeTotals {
    /// The monthly equivalent of every regular income. Nil when there are none.
    let monthly: Decimal?
    /// One-off money that arrives in the current calendar month.
    let extraThisMonth: Decimal

    init(incomes: [Income], on now: Date, calendar: Calendar = .current) {
        let regular = incomes.filter(\.isRegular)
        monthly = regular.isEmpty ? nil : regular.reduce(0) { $0 + $1.monthlyAmount }
        extraThisMonth = incomes.reduce(0) { $0 + $1.extra(inMonthOf: now, calendar: calendar) }
    }
}

extension Income {
    /// The amount of one-off money that arrives in the same month as the day given, or zero.
    func extra(inMonthOf day: Date, calendar: Calendar = .current) -> Decimal {
        guard let receivedOn, calendar.isDate(receivedOn, equalTo: day, toGranularity: .month) else { return 0 }
        return amount
    }
}

extension [Income] {
    /// The regular income the user chose, or their only one. Nil when they have several and chose none.
    var mainPay: Income? {
        let regular = filter(\.isRegular)
        return regular.first(where: \.isMainPay) ?? (regular.count == 1 ? regular.first : nil)
    }
}
