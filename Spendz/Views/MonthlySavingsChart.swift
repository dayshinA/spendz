import Charts
import SwiftUI

/// What was saved in each month as bars, with the amounts above them.
struct MonthlySavingsChart: View {
    @Environment(\.currency) private var currency
    let months: [MonthlySavings.Month]

    var body: some View {
        Chart(months) { month in
            BarMark(
                x: .value("Month", month.start, unit: .month),
                y: .value("Saved", month.saved),
                width: .fixed(24)
            )
            .cornerRadius(8)
            .foregroundStyle(.green.gradient)
            .annotation(position: month.saved < 0 ? .bottom : .top) {
                if month.saved != 0 {
                    Text(month.saved, format: .money(in: currency).precision(.fractionLength(0)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityLabel(Text(month.start, format: .dateTime.month(.wide).year()))
            .accessibilityValue(Text(month.saved, format: .money(in: currency)))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) {
                AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
            }
        }
        .chartYAxis(.hidden)
        .frame(height: 160)
        .padding(.vertical, 8)
    }
}

#Preview {
    let calendar = Calendar.current
    let months = (0..<6).map { index in
        MonthlySavings.Month(
            start: calendar.date(byAdding: .month, value: index - 5, to: calendar.startOfMonth(for: .now)) ?? .now,
            saved: [120, 80, 0, -40, 150, 60][index]
        )
    }
    List { MonthlySavingsChart(months: months) }
}
