import SwiftUI

/// Shows the income and what's left of it, or a button to add an income.
struct WhatsLeftSection: View {
    let income: Income?
    let totals: PaymentTotals
    let onEdit: () -> Void
    let onDelete: (Income) -> Void

    var body: some View {
        Section("What's left") {
            if let income {
                let left = WhatsLeft(monthlyIncome: income.monthlyAmount, totals: totals).monthly
                LabeledContent("Left each month") {
                    Text(left, format: .userCurrency)
                        .foregroundStyle(left < 0 ? .red : .primary)
                }
                .font(.headline)
                .accessibilityElement(children: .combine)

                Button(action: onEdit) {
                    LabeledContent("Monthly income", value: income.monthlyAmount, format: .userCurrency)
                }
                .foregroundStyle(.primary)
                .swipeActions {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        onDelete(income)
                    }
                }
            } else {
                Button("Add monthly income", action: onEdit)
            }
        }
        .monospacedDigit()
    }
}
