import SwiftUI

/// A payment with its category's icon, a line of detail, any flags and its price.
struct PaymentRow: View {
    @Environment(\.currency) private var currency
    let payment: Payment
    let today: Date
    /// Nil when there is nothing to add.
    let subtitle: Text?

    var body: some View {
        HStack(spacing: 12) {
            IconTile(category: payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.name)
                    .font(.headline)
                subtitle
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                PaymentFlagsView(payment: payment, today: today)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(payment.amount, format: .money(in: currency))
                    .font(.headline)
                    .monospacedDigit()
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
