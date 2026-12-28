import SwiftUI

/// An account's estimated balance, with buttons to confirm or correct it.
struct BalanceRow: View {
    @Environment(\.currency) private var currency
    let item: AccountBalances.Item
    /// Nil when it covers its payments until payday.
    let shortfall: AccountShortfall?
    let today: Date
    let onConfirm: (BalanceEstimate) -> Void
    let onChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconTile(systemImage: item.account.kind.systemImage, color: .balanceTop)
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(item.account.name)
                        Spacer()
                        amount
                    }
                    .font(.headline)
                    Group {
                        if let estimate = item.estimate {
                            BalanceStatus(daysSinceUpdate: estimate.daysSinceUpdate)
                        } else {
                            Text("No balance yet")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            if let shortfall {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                        .accessibilityHidden(true)
                    ShortfallText(shortfall: shortfall, today: today)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .explained(by: .shortfall(shortfall, currency: currency))
                }
            }
            HStack(spacing: 12) {
                if let estimate = item.estimate, estimate.daysSinceUpdate > 0 {
                    Button("That's right") { onConfirm(estimate) }
                        .buttonStyle(.borderedProminent)
                        // The accent colour is too light behind white text in dark mode.
                        .tint(.balanceTop)
                        .accessibilityLabel("That's right, \(item.account.name)")
                }
                Button(item.estimate == nil ? "Add balance" : "Change", action: onChange)
                    .buttonStyle(.bordered)
                    .accessibilityLabel(
                        item.estimate == nil ? "Add balance, \(item.account.name)" : "Change, \(item.account.name)"
                    )
            }
            .buttonBorderShape(.capsule)
            .font(.subheadline.weight(.semibold))
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var amount: some View {
        if let estimate = item.estimate {
            let text = Text(estimate.amount, format: .money(in: currency))
                .foregroundStyle(estimate.amount < 0 ? .red : .primary)
            if estimate.daysSinceUpdate > 0 {
                text.explained(by: .balance(estimate, currency: currency))
            } else {
                text
            }
        }
    }
}
