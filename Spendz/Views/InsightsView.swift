import SwiftData
import SwiftUI

/// The monthly cost of each category as bars, a link to the year ahead, then how saving towards the goals is going.
struct InsightsView: View {
    @Environment(\.currency) private var currency
    let today: Date

    @Query private var payments: [Payment]
    @Query(sort: \SavingsGoal.name) private var goals: [SavingsGoal]

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let items = CategoryBreakdown(payments: payments, on: today).items

        NavigationStack {
            List {
                if !items.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Monthly cost")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(totals.monthlyCost, format: .money(in: currency))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("\(totals.yearlyCost, format: .money(in: currency)) a year")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .listRowBackground(Color.clear)

                    Section {
                        NavigationLink {
                            YearAheadView(today: today)
                        } label: {
                            Label("Year ahead", systemImage: "calendar")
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
                if !goals.isEmpty {
                    SavingsInsightsSections(goals: goals, payments: payments, today: today)
                }
            }
            .monospacedDigit()
            .overlay {
                if items.isEmpty && goals.isEmpty {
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
