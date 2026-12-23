import SwiftUI

/// Asks whether to put some one-off money towards a goal.
struct SavingsOfferCard: View {
    @Environment(\.currency) private var currency
    let income: Income
    let onAccept: () -> Void
    let onDecline: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                IconTile(tag: income.tag)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Put some towards a goal?")
                        .font(.headline)
                    Text("\(income.name): \(income.amount, format: .money(in: currency))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: 12) {
                Button("Choose a goal", action: onAccept)
                    .buttonStyle(.borderedProminent)
                Button("Not now", action: onDecline)
                    .buttonStyle(.bordered)
            }
            .buttonBorderShape(.capsule)
            .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .monospacedDigit()
        .card()
    }
}
