import SwiftUI

/// Warns about every account that will run short before payday. Opens the balances, to check or correct them.
struct ShortfallCard: View {
    let shortfalls: [AccountShortfall]
    let daysSinceUpdate: Int
    let today: Date

    var body: some View {
        NavigationLink {
            AccountBalancesView(today: today)
        } label: {
            HStack(spacing: 12) {
                IconTile(systemImage: "exclamationmark.triangle.fill", color: .orange)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(shortfalls) { ShortfallText(shortfall: $0, today: today) }
                    BalanceStatus(daysSinceUpdate: daysSinceUpdate)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Chevron()
            }
            .card(padding: 14)
        }
        .buttonStyle(.card)
    }
}
