import Charts
import SwiftUI

/// Each category's part of the monthly cost, in the colours of the rows below it, around the total.
struct CategoryDonut: View {
    @Environment(\.currency) private var currency
    let items: [CategoryBreakdown.Item]
    let totals: PaymentTotals

    var body: some View {
        Chart(items) { item in
            SectorMark(
                angle: .value("Monthly cost", item.monthlyCost),
                innerRadius: .ratio(0.78),
                angularInset: 2
            )
            .cornerRadius(6)
            .foregroundStyle(item.category.color.gradient)
        }
        .accessibilityHidden(true)
        .frame(height: 250)
        .overlay {
            VStack(spacing: 2) {
                Text("Monthly cost")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                AmountText(totals.monthlyCost)
                Text("\(totals.yearlyCost, format: .money(in: currency)) a year")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            // The ring stays the same size, so larger text would run over it.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(maxWidth: 170)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
