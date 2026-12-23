import SwiftData
import SwiftUI

/// The monthly cost of each category as a ring and bars, a link to the year ahead, income by source, then how saving towards the goals is going.
struct InsightsView: View {
    let today: Date

    @Environment(\.currency) private var currency
    @Query private var payments: [Payment]
    @Query private var incomes: [Income]
    @Query(sort: \SavingsGoal.name) private var goals: [SavingsGoal]

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let items = CategoryBreakdown(payments: payments, on: today).items
        let income = IncomeBreakdown(incomes: incomes, payments: totals, on: today)

        NavigationStack {
            List {
                if !items.isEmpty {
                    BreakdownRing(
                        title: "Monthly cost",
                        total: totals.monthlyCost,
                        detail: Text("\(totals.yearlyCost, format: .money(in: currency)) a year"),
                        parts: items.map {
                            .init(id: $0.category.rawValue, amount: $0.monthlyCost, color: $0.category.color)
                        }
                    )
                    .listRowBackground(Color.clear)

                    Section {
                        NavigationLink {
                            YearAheadView(today: today)
                        } label: {
                            HStack(spacing: 12) {
                                IconTile(systemImage: "calendar", color: .balanceTop)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Year ahead")
                                        .font(.headline)
                                    Text("See tight and expensive months coming")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }

                    Section("By category") {
                        ForEach(items) { item in
                            NavigationLink(value: item.category) {
                                CategoryRow(item: item, highestCost: items.first?.monthlyCost ?? 0)
                            }
                        }
                    }
                }
                if !income.items.isEmpty {
                    IncomeInsightsSection(
                        breakdown: income, extra: IncomeTotals(incomes: incomes, on: today).extraThisMonth
                    )
                }
                if !goals.isEmpty {
                    SavingsInsightsSections(goals: goals, payments: payments, today: today)
                }
            }
            .monospacedDigit()
            .headerProminence(.increased)
            .screenBackground()
            .overlay {
                if items.isEmpty && income.items.isEmpty && goals.isEmpty {
                    ContentUnavailableView(
                        "Nothing to show yet",
                        systemImage: "chart.bar",
                        description: Text("Add a payment to see where your money goes.")
                    )
                }
            }
            .navigationTitle("Insights")
            .paymentDestinations(today: today)
        }
    }
}

#Preview {
    InsightsView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
