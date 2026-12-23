import SwiftUI

/// A month's cost, whether it is an expensive one, and the quarterly and yearly payments in it.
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
            if month.isExpensive {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityHidden(true)
                    Text("Expensive month")
                }
                .font(.subheadline.weight(.semibold))
            }
            if !month.occasionalPayments.isEmpty {
                Text(month.occasionalPayments.map(\.name), format: .list(type: .and))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
