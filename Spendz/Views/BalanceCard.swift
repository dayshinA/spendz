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
        VStack(alignment: .leading, spacing: 18) {
            if let income {
                figures(for: income)
            } else {
                Text("What's left each month?")
                    .font(.title.bold())
                Text("Add what you take home to see how much is left after your payments.")
                    .font(.subheadline)
                    .opacity(0.85)
                Button(action: onEdit) {
                    Text("Add income")
                        .font(.headline)
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .tint(.white)
                .foregroundStyle(.balanceBottom)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .foregroundStyle(.white)
        .monospacedDigit()
        .background { BrandBackground().clipShape(.rect(cornerRadius: 32)) }
        .shadow(color: .balanceTop.opacity(0.3), radius: 18, y: 10)
    }

    @ViewBuilder
    private func figures(for income: Income) -> some View {
        let left = WhatsLeft(monthlyIncome: income.monthlyAmount, totals: totals)

        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Left each month")
                    .font(.subheadline.weight(.medium))
                    .opacity(0.85)
                AmountText(left.monthly)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button("Edit income", systemImage: "pencil", action: onEdit)
                .labelStyle(.iconOnly)
                .font(.headline)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.16), in: .circle)
        }

        VStack(alignment: .leading, spacing: 8) {
            ShareBar(share: left.committedShare, fill: .white)
                .background(.white.opacity(0.2), in: .capsule)
                .animation(.snappy, value: left.committedShare)
            Text("\(totals.monthlyCost, format: .money(in: currency)) of \(income.monthlyAmount, format: .money(in: currency)) goes on payments")
                .font(.footnote)
                .opacity(0.85)
        }
        if left.monthly < 0 {
            Label("Your payments cost more than your income.", systemImage: "exclamationmark.triangle.fill")
                .font(.footnote.bold())
        }

        if let untilPayday = LeftUntilPayday(income: income, payments: payments, from: today) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Left until payday")
                        .font(.subheadline.weight(.semibold))
                    Text(untilPayday.nextPayday, format: .dateTime.weekday().day().month())
                        .font(.footnote)
                        .opacity(0.85)
                }
                Spacer()
                Text(untilPayday.amount, format: .money(in: currency))
                    .font(.title3.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.white.opacity(0.12), in: .rect(cornerRadius: 18))
            .accessibilityElement(children: .combine)
        } else {
            Button(action: onEdit) {
                Label("Add payday", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.white.opacity(0.16), in: .capsule)
            }
        }
    }
}

#Preview {
    BalanceCard(
        income: Income(amount: 2400, paydayOfMonth: 28),
        totals: PaymentTotals(amount: 940, frequency: .monthly),
        payments: [],
        today: .now,
        onEdit: {}
    )
    .padding()
}
