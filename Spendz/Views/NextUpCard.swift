import SwiftUI

/// A payment due soon, as a small card for the row on the Home tab.
struct NextUpCard: View {
    @Environment(\.currency) private var currency
    @ScaledMetric private var width = 150
    let item: UpcomingPayments.Item
    let today: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            IconTile(category: item.payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.payment.name)
                    .font(.subheadline.weight(.medium))
                Text(item.payment.ownCost, format: .money(in: currency))
                    .font(.title3.bold())
                    .monospacedDigit()
                Text(DueDay.title(for: item.date, today: today))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
        .frame(width: width, alignment: .leading)
        .card(padding: 16)
        .accessibilityElement(children: .combine)
    }
}
