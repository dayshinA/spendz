import SwiftUI

/// A month's cost, what it leaves of the income, whether it is a tight or expensive one,
/// and the quarterly and yearly payments in it.
struct YearAheadMonthRow: View {
    @Environment(\.currency) private var currency
    let month: YearAhead.Month

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(month.start, format: .dateTime.month(.wide).year())
                Spacer()
                Text(month.total, format: .money(in: currency))
            }
            .font(.headline)
            if let income = month.income, let left = month.left {
                if month.isTight {
                    warning("Tight month: \(-left, format: .money(in: currency)) short", color: .red)
                } else {
                    Text("\(left, format: .money(in: currency)) left of \(income, format: .money(in: currency))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            if month.isExpensive {
                warning("Expensive month", color: .orange)
            }
            if !month.occasionalPayments.isEmpty {
                Text(month.occasionalPayments.map(\.name), format: .list(type: .and))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func warning(_ text: LocalizedStringKey, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(color)
                .accessibilityHidden(true)
            Text(text)
        }
        .font(.subheadline.weight(.semibold))
    }
}
