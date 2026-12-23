import SwiftUI

/// What one tag's income adds up to.
struct IncomeTagRow: View {
    @Environment(\.currency) private var currency
    let item: IncomeBreakdown.Item

    var body: some View {
        HStack(spacing: 12) {
            IconTile(tag: item.tag)
            Text(item.tag.title)
            Spacer()
            Text(item.amount, format: .money(in: currency))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .font(.headline)
        .accessibilityElement(children: .combine)
    }
}
