import SwiftUI

/// Essentials, subscriptions or the rest: the monthly cost, and its share of all payments as a bar.
struct SpendingSplitRow: View {
    @Environment(\.currency) private var currency
    let item: SpendingSplit.Item

    var body: some View {
        HStack(spacing: 12) {
            IconTile(systemImage: item.part.systemImage, color: item.part.color)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.part.title)
                    Spacer()
                    Text(item.monthlyCost, format: .money(in: currency))
                        // Never shrinks or wraps, so a long title wraps instead.
                        .fixedSize()
                }
                .font(.headline)
                ShareBar(share: item.share, fill: item.part.color.gradient)
                Text("\(item.share, format: .percent.precision(.fractionLength(0))) of your payments")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private extension SpendingSplit.Part {
    var title: LocalizedStringResource {
        switch self {
        case .essentials: "Essentials"
        case .subscriptions: "Subscriptions"
        case .other: "Everything else"
        }
    }

    var systemImage: String {
        switch self {
        case .essentials: "house.fill"
        case .subscriptions: "repeat"
        case .other: "square.grid.2x2.fill"
        }
    }

    var color: Color {
        switch self {
        case .essentials: .blue
        case .subscriptions: .purple
        case .other: .gray
        }
    }
}
