import SwiftData
import SwiftUI

/// The monthly cost of each category as a ring and bars, a link to the year ahead, then how saving towards the goals is going.
struct InsightsView: View {
    let today: Date

    @Query private var payments: [Payment]
    @Query(sort: \SavingsGoal.name) private var goals: [SavingsGoal]

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let items = CategoryBreakdown(payments: payments, on: today).items

        NavigationStack {
            List {
                if !items.isEmpty {
                    CategoryDonut(items: items, totals: totals)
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
                                    Text("See your expensive months coming")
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
                if !goals.isEmpty {
                    SavingsInsightsSections(goals: goals, payments: payments, today: today)
                }
            }
            .monospacedDigit()
            .headerProminence(.increased)
            .screenBackground()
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
