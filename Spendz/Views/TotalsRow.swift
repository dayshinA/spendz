import SwiftUI

/// How many payments there are and what they cost, as tiles. Stacks them at the largest text sizes.
struct TotalsRow: View {
    @Environment(\.currency) private var currency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let totals: PaymentTotals

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            tile("Payments", Text(totals.count, format: .number))
            tile("Monthly cost", Text(totals.monthlyCost, format: .money(in: currency)))
            tile("Yearly cost", Text(totals.yearlyCost, format: .money(in: currency)))
        }
        // Keeps the tiles the same height.
        .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ title: LocalizedStringKey, _ value: Text) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            value
                .font(.subheadline.bold())
                .monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
