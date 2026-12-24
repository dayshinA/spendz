import SwiftUI

/// A payment due soon, as a line in the card on the Home tab.
/// The cost moves below the name at the largest text sizes.
struct NextUpRow: View {
    @Environment(\.currency) private var currency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let item: UpcomingPayments.Item
    let today: Date

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            IconTile(category: item.payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.payment.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(DueDay.title(for: item.date, today: today))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(item.payment.ownCost, format: .money(in: currency))
                .font(.headline)
                .monospacedDigit()
        }
        .padding(.vertical, 12)
        // Makes the gap in the middle tappable in a plain button.
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
