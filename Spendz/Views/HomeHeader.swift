import SwiftUI

/// The purple top of Home: what's left of the regular income each month and until payday, or a button to add an income.
struct HomeHeader: View {
    @Environment(\.currency) private var currency
    let income: IncomeTotals
    let incomes: [Income]
    let totals: PaymentTotals
    let payments: [Payment]
    let today: Date
    let onAdd: () -> Void
    let onEdit: () -> Void
    let onAddPayday: (Income) -> Void

    var body: some View {
        VStack(spacing: 16) {
            if let monthly = income.monthly {
                figures(for: monthly)
            } else {
                Text("What's left each month?")
                    .font(.title.bold())
                Text("Add what you take home to see how much is left after your payments.")
                    .font(.subheadline)
                    .opacity(0.85)
                Button(action: onAdd) {
                    Text("Add income")
                        .font(.headline)
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .tint(.white)
                .foregroundStyle(.balanceBottom)
                extra
                // One-off money can be there before any regular income.
                if incomes.contains(where: { !$0.isRegular }) {
                    Button("See your income", action: onEdit)
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .tourTarget(.whatsLeft)
        .padding(.horizontal, 20)
        .foregroundStyle(.white)
        .monospacedDigit()
    }

    @ViewBuilder
    private func figures(for monthlyIncome: Decimal) -> some View {
        let left = WhatsLeft(monthlyIncome: monthlyIncome, totals: totals)
        let mainPay = incomes.mainPay

        VStack(spacing: 2) {
            HStack(spacing: 8) {
                Text("Left each month")
                    .font(.subheadline.weight(.medium))
                    // Read out with the amount instead.
                    .accessibilityHidden(true)
                CalculationButton {
                    .leftEachMonth(incomes: incomes, payments: payments, on: today, currency: currency)
                }
            }
            .opacity(0.85)
            AmountText(left.monthly, size: 56)
                .accessibilityLabel("Left each month, \(left.monthly, format: .money(in: currency))")
        }

        VStack(spacing: 8) {
            ShareBar(share: left.committedShare, fill: .white)
                .background(.white.opacity(0.2), in: .capsule)
                .animation(.snappy, value: left.committedShare)
            Text("\(totals.monthlyCost, format: .money(in: currency)) of \(monthlyIncome, format: .money(in: currency)) goes on payments")
                .font(.footnote)
                .opacity(0.85)
        }
        .padding(.horizontal, 20)
        if left.monthly < 0 {
            Label("Your payments cost more than your income.", systemImage: "exclamationmark.triangle.fill")
                .font(.footnote.bold())
        }

        extra

        HStack(spacing: 10) {
            if let mainPay, let untilPayday = LeftUntilPayday(income: mainPay, payments: payments, from: today) {
                let amount = untilPayday.amount.formatted(.money(in: currency))
                let day = untilPayday.nextPayday.formatted(.dateTime.weekday().day().month())
                HStack(spacing: 6) {
                    // No weekday, so that it fits on one line beside the button.
                    Text("**\(amount)** until payday, \(untilPayday.nextPayday, format: .dateTime.day().month())")
                        .font(.subheadline)
                        .accessibilityLabel("Left until payday, \(day), \(amount)")
                    CalculationButton {
                        .leftUntilPayday(income: mainPay, payments: payments, from: today, currency: currency)
                    }
                }
                .pill()
            } else {
                Button { mainPay.map(onAddPayday) ?? onEdit() } label: {
                    Label(mainPay == nil ? "Choose your main pay" : "Add payday", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .pill()
                }
            }
            Button(action: onEdit) {
                Label("Edit income", systemImage: "pencil")
                    .labelStyle(.iconOnly)
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.16), in: .circle)
            }
        }
    }

    @ViewBuilder
    private var extra: some View {
        if income.extraThisMonth > 0 {
            Label("+\(income.extraThisMonth, format: .money(in: currency)) extra this month", systemImage: "banknote.fill")
                .font(.subheadline.weight(.semibold))
        }
    }
}

private extension View {
    /// A faint rounded panel on the purple, as tall as a button.
    func pill() -> some View {
        self
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(.white.opacity(0.16), in: .rect(cornerRadius: 22))
    }
}

/// The purple behind the top of Home. Its top edge is one colour, so that it runs on from the navigation bar.
struct HomeHeaderBackground: View {
    var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.5], [0.55, 0.45], [1, 0.4],
                [0, 1], [0.45, 1], [1, 1],
            ],
            colors: [
                .balanceTop, .balanceTop, .balanceTop,
                .balanceTop, .balanceTop, .balanceGlow,
                .balanceBottom, .balanceBottom, .balanceTop,
            ]
        )
        .clipShape(.rect(bottomLeadingRadius: 36, bottomTrailingRadius: 36))
        .background(alignment: .top) {
            // Fills the gap when the screen is pulled down.
            Color.balanceTop
                .frame(height: 800)
                .offset(y: -799)
        }
    }
}

#Preview {
    HomeHeader(
        income: IncomeTotals(incomes: [Income(amount: 2400)], on: .now),
        incomes: [Income(amount: 2400, paydayOfMonth: 28)],
        totals: PaymentTotals(amount: 940, frequency: .monthly),
        payments: [],
        today: .now,
        onAdd: {},
        onEdit: {},
        onAddPayday: { _ in }
    )
    .background { HomeHeaderBackground() }
}
