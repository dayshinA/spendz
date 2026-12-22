import SwiftUI

/// What cutting every flagged payment would save. The last row opens the list of them.
struct FlaggedSection: View {
    let flagged: FlaggedPayments

    var body: some View {
        Section("If you cancel flagged payments") {
            LabeledContent("Monthly saving", value: flagged.saving.monthlyCost, format: .userCurrency)
            LabeledContent("Yearly saving", value: flagged.saving.yearlyCost, format: .userCurrency)
            NavigationLink {
                FlaggedPaymentsView(flagged: flagged)
            } label: {
                LabeledContent("Flagged payments", value: flagged.payments.count, format: .number)
            }
        }
        .monospacedDigit()
    }
}
