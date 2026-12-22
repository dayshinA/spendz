import SwiftData
import SwiftUI

/// The monthly cost of each category as bars. Each one opens its payments.
struct InsightsView: View {
    let today: Date

    @Query private var payments: [Payment]

    var body: some View {
        let totals = PaymentTotals(payments: payments)
        let items = CategoryBreakdown(payments: payments).items

        NavigationStack {
            List {
                if !items.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Monthly cost")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(totals.monthlyCost, format: .userCurrency)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("\(totals.yearlyCost, format: .userCurrency) a year")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .listRowBackground(Color.clear)

                    Section("By category") {
                        ForEach(items) { item in
                            NavigationLink(value: item.category) {
                                CategoryRow(item: item, highestCost: items.first?.monthlyCost ?? 0)
                            }
                        }
                    }
                }
            }
            .monospacedDigit()
            .overlay {
                if items.isEmpty {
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
