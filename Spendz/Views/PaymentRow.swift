import SwiftUI

/// A payment with its category's icon, a line of detail, any flags and its price.
struct PaymentRow: View {
    @Environment(\.currency) private var currency
    let payment: Payment
    let subtitle: Text

    var body: some View {
        HStack(spacing: 12) {
            IconTile(category: payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.name)
                    .font(.headline)
                subtitle
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                PaymentFlagsView(payment: payment)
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
    /// Shows when the payment next leaves the account.
    init(payment: Payment, today: Date) {
        let next = PaymentSchedule(firstDate: payment.paymentDate, frequency: payment.frequency).nextDate(from: today)
        self.init(payment: payment, subtitle: Text(next.map { DueDay.title(for: $0, today: today) } ?? ""))
    }
}
