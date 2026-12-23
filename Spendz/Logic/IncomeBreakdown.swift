import Foundation

/// This month's income by tag, highest first: a month of each regular income, plus one-off money arriving this month.
struct IncomeBreakdown {
    struct Item: Identifiable {
        let tag: IncomeTag
        let amount: Decimal

        var id: IncomeTag { tag }
    }

    let items: [Item]
    let total: Decimal
    /// What regular work pay leaves after a month's payments, negative when it doesn't cover them.
    /// Nil without work pay or without payments.
    let workPayLeft: Decimal?

    init(incomes: [Income], payments: PaymentTotals, on now: Date, calendar: Calendar = .current) {
        let groups = Dictionary(grouping: incomes, by: \.tag)
        // Starts from allCases so that equal amounts always keep the same order.
        items = IncomeTag.allCases
            .map { tag in
                Item(tag: tag, amount: (groups[tag] ?? []).reduce(0) {
                    $0 + $1.monthlyAmount + $1.extra(inMonthOf: now, calendar: calendar)
                })
            }
            .filter { $0.amount > 0 }
            .sorted { $0.amount > $1.amount }
        total = items.reduce(0) { $0 + $1.amount }

        let workPay = (groups[.work] ?? []).reduce(0) { $0 + $1.monthlyAmount }
        workPayLeft = workPay > 0 && payments.monthlyCost > 0 ? workPay - payments.monthlyCost : nil
    }
}
