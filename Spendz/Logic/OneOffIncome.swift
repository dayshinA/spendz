import Foundation

/// One-off money arriving in the current calendar year by tag, highest first.
struct OneOffIncome {
    let items: [IncomeBreakdown.Item]

    var total: Decimal { items.reduce(0) { $0 + $1.amount } }

    init(incomes: [Income], inYearOf now: Date, calendar: Calendar = .current) {
        let thisYear = incomes.filter { income in
            income.receivedOn.map { calendar.isDate($0, equalTo: now, toGranularity: .year) } ?? false
        }
        let groups = Dictionary(grouping: thisYear, by: \.tag)
        // Starts from allCases so that equal amounts always keep the same order.
        items = IncomeTag.allCases
            .compactMap { tag in
                groups[tag].map { .init(tag: tag, amount: $0.reduce(0) { $0 + $1.amount }) }
            }
            .sorted { $0.amount > $1.amount }
    }
}
