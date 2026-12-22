import SwiftUI

struct TotalsSection: View {
    let totals: PaymentTotals
    let payments: [Payment]

    var body: some View {
        Section("Totals") {
            LabeledContent("Payments", value: totals.count, format: .number)
            LabeledContent("Monthly cost", value: totals.monthlyCost, format: .userCurrency)
            LabeledContent("Yearly cost", value: totals.yearlyCost, format: .userCurrency)
            NavigationLink("By category") {
                CategoryBreakdownView(breakdown: CategoryBreakdown(payments: payments), totals: totals)
            }
        }
        .monospacedDigit()
    }
}
