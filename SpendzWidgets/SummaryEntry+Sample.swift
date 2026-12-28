import Foundation

extension SummaryEntry {
    /// Made-up figures for the widget gallery, the placeholder and previews.
    static var sample: SummaryEntry {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today) ?? today }
        func due(_ name: String, _ category: PaymentCategory, _ cost: Decimal, in days: Int) -> WidgetSummary.Due {
            WidgetSummary.Due(id: .init(paymentID: UUID(), date: day(days)), name: name, category: category, cost: cost)
        }

        return SummaryEntry(date: .now, summary: WidgetSummary(
            currency: .suggested(),
            whatsLeft: WhatsLeft(monthlyIncome: 2400, monthlyCost: 940),
            untilPayday: LeftUntilPayday(nextPayday: day(12), amount: 1460),
            hasBalance: true,
            safeToSpend: .init(amount: 385, nextPayday: day(12)),
            short: nil,
            due: [
                due("Gym", .health, 25, in: 1),
                due("Phone", .phoneAndInternet, 18, in: 3),
                due("Rent", .housing, 750, in: 5),
                due("Electricity", .utilities, 64, in: 9),
                due("Music", .entertainment, 11, in: 14),
                due("Car insurance", .insurance, 42, in: 20),
            ]
        ))
    }
}
