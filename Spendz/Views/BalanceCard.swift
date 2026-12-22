import SwiftUI

/// The headline figure: what's left of the income each month and until payday, or a button to add an income.
struct BalanceCard: View {
    @Environment(\.currency) private var currency
    let income: Income?
    let totals: PaymentTotals
    let payments: [Payment]
    let today: Date
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let income {
                figures(for: income)
            } else {
                Text("What's left each month?")
                    .font(.title2.bold())
                Text("Add what you take home to see how much is left after your payments.")
                    .font(.subheadline)
                Button("Add monthly income", action: onEdit)
                    .buttonStyle(.borderedProminent)
                    .tint(.white)
                    .foregroundStyle(.balanceBottom)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .foregroundStyle(.white)
        .monospacedDigit()
        .background(
            LinearGradient(colors: [.balanceTop, .balanceBottom], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: .rect(cornerRadius: 28)
        )
    }

    @ViewBuilder
    private func figures(for income: Income) -> some View {
        let left = WhatsLeft(monthlyIncome: income.monthlyAmount, totals: totals)

        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Left each month")
                    .font(.subheadline)
                Text(left.monthly, format: .money(in: currency))
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button("Edit income", systemImage: "pencil", action: onEdit)
                .labelStyle(.iconOnly)
                .font(.headline)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.18), in: .circle)
        }

        VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: left.committedShare)
                .tint(.white)
                .accessibilityHidden(true)
            Text("\(totals.monthlyCost, format: .money(in: currency)) of \(income.monthlyAmount, format: .money(in: currency)) goes on payments")
                .font(.footnote)
        }
        if left.monthly < 0 {
            Label("Your payments cost more than your income.", systemImage: "exclamationmark.triangle.fill")
                .font(.footnote.bold())
        }

        Divider().overlay(.white.opacity(0.4))

        if let untilPayday = leftUntilPayday(income) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Left until payday")
                        .font(.subheadline.weight(.semibold))
                    Text(untilPayday.nextPayday, format: .dateTime.weekday().day().month())
                        .font(.footnote)
                }
                Spacer()
                Text(untilPayday.amount, format: .money(in: currency))
                    .font(.title3.bold())
            }
            .accessibilityElement(children: .combine)
        } else {
            Button(action: onEdit) {
                Label("Add payday", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
            }
        }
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

#Preview {
    BalanceCard(
        income: Income(monthlyAmount: 2400, paydayOfMonth: 28),
        totals: PaymentTotals(amount: 940, frequency: .monthly),
        payments: [],
        today: .now,
        onEdit: {}
    )
    .padding()
}
