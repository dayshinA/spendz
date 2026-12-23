import SwiftUI

/// This month's income by tag, and whether work pay alone covers the payments.
struct IncomeInsightsSection: View {
    @Environment(\.currency) private var currency
    let breakdown: IncomeBreakdown
    let extra: Decimal

    var body: some View {
        Section {
            BreakdownRing(
                title: "This month",
                total: breakdown.total,
                detail: extra > 0 ? Text("with \(extra, format: .money(in: currency)) extra") : nil,
                parts: breakdown.items.map { .init(id: $0.tag.rawValue, amount: $0.amount, color: $0.tag.color) }
            )
            ForEach(breakdown.items) { item in
                HStack(spacing: 12) {
                    IconTile(tag: item.tag)
                    Text(item.tag.title)
                    Spacer()
                    Text(item.amount, format: .money(in: currency))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .font(.headline)
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("Income by source")
        } footer: {
            if let left = breakdown.workPayLeft {
                if left >= 0 {
                    Text("Your work pay covers all your payments, with \(left, format: .money(in: currency)) a month to spare.")
                } else {
                    Text("Your work pay is \(-left, format: .money(in: currency)) a month short of covering your payments.")
                }
            }
        }
    }
}
