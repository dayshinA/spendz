import SwiftUI

/// Shows the income and what's left of it each month and until payday, or a button to add an income.
struct WhatsLeftSection: View {
    let income: Income?
    let totals: PaymentTotals
    let payments: [Payment]
    let today: Date
    let onEdit: () -> Void
    let onDelete: (Income) -> Void

    var body: some View {
        Section("What's left") {
            if let income {
                let left = WhatsLeft(monthlyIncome: income.monthlyAmount, totals: totals).monthly
                LabeledContent("Left each month") {
                    amountText(left)
                }
                .font(.headline)
                .accessibilityElement(children: .combine)

                if let untilPayday = leftUntilPayday(income) {
                    LabeledContent {
                        amountText(untilPayday.amount)
                    } label: {
                        Text("Left until payday")
                        Text(untilPayday.nextPayday, format: .dateTime.weekday().day().month())
                    }
                    .accessibilityElement(children: .combine)
                } else {
                    Button("Add payday", action: onEdit)
                }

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

    private func amountText(_ amount: Decimal) -> some View {
        Text(amount, format: .userCurrency)
            .foregroundStyle(amount < 0 ? .red : .primary)
    }

    private func leftUntilPayday(_ income: Income) -> LeftUntilPayday? {
        guard let paydayOfMonth = income.paydayOfMonth else { return nil }
        return LeftUntilPayday(
            monthlyIncome: income.monthlyAmount,
            paydayOfMonth: paydayOfMonth,
            payments: payments,
            from: today
        )
    }
}
