import SwiftUI

/// Which account will be short, when and by how much, with where the money could come from.
struct ShortfallText: View {
    @Environment(\.currency) private var currency
    let shortfall: AccountShortfall
    let today: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            warning
                .font(.subheadline.weight(.semibold))
            advice
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .monospacedDigit()
    }

    private var warning: Text {
        let name = shortfall.account.name
        let day = DueDay.phrase(for: shortfall.first.date, today: today)
        let first = shortfall.firstAmount.formatted(.money(in: currency))
        guard shortfall.amount > shortfall.firstAmount else {
            return Text("\(name) will be \(first) short \(day)")
        }
        return Text("\(name) will be \(first) short \(day), and up to \(shortfall.amount, format: .money(in: currency)) before payday")
    }

    private var advice: Text {
        if let cover = shortfall.cover {
            Text("Move \(shortfall.amount, format: .money(in: currency)) from \(cover.name).")
        } else {
            Text("None of your other accounts can cover it.")
        }
    }
}
