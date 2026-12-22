import Foundation

/// What each category costs a month, highest first. Categories without active payments are left out.
struct CategoryBreakdown {
    struct Item: Identifiable {
        let category: PaymentCategory
        let monthlyCost: Decimal

        var id: PaymentCategory { category }
    }

    let items: [Item]

    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        let groups = Dictionary(grouping: payments.active(on: now, calendar: calendar), by: \.category)
        // Starts from allCases so that equal costs always keep the same order.
        items = PaymentCategory.allCases
            .compactMap { category in
                groups[category].map {
                    Item(
                        category: category,
                        monthlyCost: PaymentTotals(payments: $0, on: now, calendar: calendar).monthlyCost
                    )
                }
            }
            .sorted { $0.monthlyCost > $1.monthlyCost }
    }
}
