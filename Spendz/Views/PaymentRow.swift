import SwiftUI

/// A payment with its category's icon, a line of detail, any flags and what it costs the user.
/// The cost moves below the name at the largest text sizes.
struct PaymentRow: View {
    @Environment(\.currency) private var currency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let payment: Payment
    let today: Date
    /// Nil when there is nothing to add.
    let subtitle: Text?

    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            IconTile(category: payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.name)
                    .font(.headline)
                subtitle
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                PaymentFlagsView(payment: payment, today: today)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: isStacked ? .leading : .trailing, spacing: 2) {
                // The user's share, so the rows add up to the totals.
                Text(payment.ownCost, format: .money(in: currency))
                    .font(.headline)
                    .monospacedDigit()
                if payment.ownShare != nil {
                    Text("of \(payment.amount, format: .money(in: currency))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Text(payment.frequency.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        // Makes the gap in the middle tappable in a plain button.
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension PaymentRow {
    /// Shows when the payment next leaves the account, if it still does.
    init(payment: Payment, today: Date) {
        let next = payment.isActive(on: today) ? payment.schedule().nextDate(from: today) : nil
        self.init(payment: payment, today: today, subtitle: next.map { Text(DueDay.title(for: $0, today: today)) })
    }
}
