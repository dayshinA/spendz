import SwiftUI

/// What the current accounts can spare until payday, always marked as an estimate.
struct SafeToSpendCard: View {
    @Environment(\.currency) private var currency
    let safe: SafeToSpend

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text("Safe to spend")
                    .font(.headline)
                    // Read out with the amount instead.
                    .accessibilityHidden(true)
                CalculationButton { .safeToSpend(safe, currency: currency) }
            }
            AmountText(safe.amount, size: 36)
                .foregroundStyle(safe.amount < 0 ? .red : .primary)
                .accessibilityLabel("Safe to spend, \(safe.amount, format: .money(in: currency))")
            Group {
                Text("Estimate until payday, \(safe.nextPayday, format: .dateTime.weekday().day().month())")
                if safe.daysSinceUpdate > 0 {
                    Text("Balances updated ^[\(safe.daysSinceUpdate) day](inflect: true) ago")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if safe.amount < 0 {
                StatusLabel(.warning, "Your payments before payday need more than you have.")
                    .font(.subheadline)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
