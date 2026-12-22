import SwiftUI

struct PaymentRow: View {
    let payment: Payment

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(payment.name)
                    .font(.headline)
                Text("\(Text(payment.type.title)) · \(payment.paymentDate, format: .dateTime.day().month().year())")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                PaymentFlagsView(payment: payment)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(payment.amount, format: .userCurrency)
                    .font(.headline)
                    .monospacedDigit()
                Text(payment.frequency.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
