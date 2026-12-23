import Charts
import SwiftUI

/// A category's monthly cost as a bar. Every bar shares one scale, so rows can be compared.
struct CategoryRow: View {
    @Environment(\.currency) private var currency
    let item: CategoryBreakdown.Item
    let highestCost: Decimal

    var body: some View {
        HStack(spacing: 12) {
            IconTile(category: item.category)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.category.title)
                    Spacer()
                    Text(item.monthlyCost, format: .money(in: currency))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .font(.headline)
                bar
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var bar: some View {
        Chart {
            BarMark(
                x: .value("Monthly cost", item.monthlyCost),
                y: .value("Category", item.category.rawValue),
                height: .fixed(8)
            )
            .cornerRadius(4)
            .foregroundStyle(item.category.color.gradient)
        }
        .chartXScale(domain: 0...highestCost)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

#Preview {
    List {
        CategoryRow(item: .init(category: .housing, monthlyCost: 850), highestCost: 850)
        CategoryRow(item: .init(category: .phoneAndInternet, monthlyCost: 32), highestCost: 850)
    }
}
