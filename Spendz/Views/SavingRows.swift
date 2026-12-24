import SwiftUI

/// What cancelling a payment saves, and a link to its cancel page.
struct SavingRows: View {
    @Environment(\.currency) private var currency
    let payment: Payment

    var body: some View {
        let saving = PaymentTotals(amount: payment.ownCost, frequency: payment.frequency)
        LabeledContent("Monthly saving", value: saving.monthlyCost, format: .money(in: currency))
            .explained(by: .cost(
                name: payment.name, amount: payment.ownCost, frequency: payment.frequency, currency: currency
            ))
        LabeledContent("Yearly saving", value: saving.yearlyCost, format: .money(in: currency))
        if let cancelURL = payment.cancelURL {
            CancelPageLink(url: cancelURL)
        }
    }
}
