import SwiftUI

/// Lists each flagged payment with its own saving and a link to its cancel page.
struct FlaggedPaymentsView: View {
    let flagged: FlaggedPayments

    var body: some View {
        List(flagged.payments) { payment in
            let saving = PaymentTotals(payments: [payment])
            Section {
                VStack(alignment: .leading) {
                    Text(payment.name)
                        .font(.headline)
                    PaymentFlagsView(payment: payment)
                }
                .accessibilityElement(children: .combine)
                LabeledContent("Monthly saving", value: saving.monthlyCost, format: .userCurrency)
                LabeledContent("Yearly saving", value: saving.yearlyCost, format: .userCurrency)
                if let cancelURL = payment.cancelURL {
                    Link(destination: cancelURL) {
                        Label("Open cancel page", systemImage: "arrow.up.right.square")
                    }
                }
            }
        }
        .monospacedDigit()
        .navigationTitle("Flagged payments")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    let payments = [
        Payment(
            name: "Gym", amount: 30, frequency: .monthly, paymentDate: .now, type: .directDebit, category: .health,
            isCancelSoon: true, cancelURL: URL(string: "https://example.com/cancel")
        ),
        Payment(
            name: "Music", amount: 11, frequency: .monthly, paymentDate: .now, type: .subscription,
            category: .entertainment, trialEndDate: .now
        ),
    ]
    NavigationStack {
        FlaggedPaymentsView(flagged: FlaggedPayments(payments: payments))
    }
}
