import SwiftUI

/// What cancelling a payment saves, and a link to its cancel page.
struct SavingRows: View {
    @Environment(\.currency) private var currency
    let payment: Payment

    var body: some View {
        let saving = PaymentTotals(payments: [payment])
        LabeledContent("Monthly saving", value: saving.monthlyCost, format: .money(in: currency))
        LabeledContent("Yearly saving", value: saving.yearlyCost, format: .money(in: currency))
        if let cancelURL = payment.cancelURL {
            Link(destination: cancelURL) {
                Label("Open cancel page", systemImage: "arrow.up.right.square")
            }
        }
    }
}
