import SwiftUI

/// The Insights screen's income: this month by tag, how much of it goes on payments, and the year's one-off money.
struct IncomeInsightsSections: View {
    @Environment(\.currency) private var currency
    let incomes: [Income]
    let payments: [Payment]
    let today: Date

    var body: some View {
        let costs = PaymentTotals(payments: payments, on: today)
        let totals = IncomeTotals(incomes: incomes, on: today)
        let breakdown = IncomeBreakdown(incomes: incomes, payments: costs, on: today)
        let oneOff = OneOffIncome(incomes: incomes, inYearOf: today)

        if breakdown.items.isEmpty && oneOff.items.isEmpty {
            ContentUnavailableView(
                "No income to show",
                systemImage: "banknote",
                description: Text("Add your income on Home to see where it comes from and how much is spoken for.")
            )
            .listRowBackground(Color.clear)
        }
        if !breakdown.items.isEmpty {
            thisMonth(breakdown, extra: totals.extraThisMonth)
        }
        if let monthly = totals.monthly, monthly > 0, costs.monthlyCost > 0 {
            spokenFor(monthly, costs)
        }
        if !oneOff.items.isEmpty {
            Section {
                ForEach(oneOff.items) { IncomeTagRow(item: $0) }
            } header: {
                Text("One-off money this year")
            } footer: {
                Text("\(oneOff.total, format: .money(in: currency)) altogether.")
            }
        }
    }

    private func thisMonth(_ breakdown: IncomeBreakdown, extra: Decimal) -> some View {
        Section {
            BreakdownRing(
                title: "This month",
                total: breakdown.total,
                detail: extra > 0 ? Text("with \(extra, format: .money(in: currency)) extra") : nil,
                parts: breakdown.items.map { .init(id: $0.tag.rawValue, amount: $0.amount, color: $0.tag.color) }
            )
            ForEach(breakdown.items) { IncomeTagRow(item: $0) }
        } header: {
            Text("Income by source")
                .explained(by: .incomeThisMonth(incomes: incomes, breakdown: breakdown, on: today, currency: currency))
        } footer: {
            if let left = breakdown.workPayLeft {
                if left >= 0 {
                    Text("Your work pay covers all your payments, with \(left, format: .money(in: currency)) a month to spare.")
                } else {
                    Text("Your work pay is \(-left, format: .money(in: currency)) a month short of covering your payments.")
                }
            }
        }
    }

    private func spokenFor(_ monthlyIncome: Decimal, _ costs: PaymentTotals) -> some View {
        let left = WhatsLeft(monthlyIncome: monthlyIncome, totals: costs)
        let isOver = left.monthly < 0
        let color: Color = isOver ? .orange : .accentColor

        return Section {
            VStack(alignment: .leading, spacing: 8) {
                if isOver {
                    Text("More than you earn goes on payments")
                        .font(.headline)
                } else {
                    Text("\(left.committedShare, format: .percent.precision(.fractionLength(0))) goes on payments")
                        .font(.headline)
                }
                ShareBar(share: left.committedShare, fill: color.gradient)
                    .background(color.opacity(0.15), in: .capsule)
                Text("\(costs.monthlyCost, format: .money(in: currency)) of \(monthlyIncome, format: .money(in: currency)) a month")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        } header: {
            Text("Already spoken for")
                .explained(by: .shareOfIncome(monthlyIncome: monthlyIncome, monthlyCost: costs.monthlyCost))
        } footer: {
            Text("Counts your regular income, not one-off money.")
        }
    }
}
