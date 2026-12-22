import Charts
import SwiftUI

/// Shows the monthly cost of each category as bars.
struct CategoryBreakdownView: View {
    let breakdown: CategoryBreakdown
    let totals: PaymentTotals

    var body: some View {
        List {
            Section {
                LabeledContent("Monthly cost", value: totals.monthlyCost, format: .userCurrency)
                    .font(.headline)
            }
            Section {
                ForEach(breakdown.items) { item in
                    VStack(alignment: .leading) {
                        LabeledContent {
                            Text(item.monthlyCost, format: .userCurrency)
                        } label: {
                            Text(item.category.title)
                        }
                        bar(for: item)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .monospacedDigit()
        .navigationTitle("By category")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Every bar shares one scale, so their lengths can be compared between rows.
    private func bar(for item: CategoryBreakdown.Item) -> some View {
        Chart {
            BarMark(
                x: .value("Monthly cost", item.monthlyCost),
                y: .value("Category", item.category.rawValue),
                height: .fixed(12)
            )
        }
        .chartXScale(domain: 0...(breakdown.items.first?.monthlyCost ?? 1))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: 12)
        .accessibilityHidden(true)
    }
}

#Preview {
    let payments = [
        Payment(name: "Rent", amount: 850, frequency: .monthly, paymentDate: .now, type: .standingOrder, category: .housing),
        Payment(name: "Broadband", amount: 32, frequency: .monthly, paymentDate: .now, type: .directDebit, category: .phoneAndInternet),
        Payment(name: "Car insurance", amount: 540, frequency: .yearly, paymentDate: .now, type: .bill, category: .insurance),
    ]
    NavigationStack {
        CategoryBreakdownView(
            breakdown: CategoryBreakdown(payments: payments),
            totals: PaymentTotals(payments: payments)
        )
    }
}
