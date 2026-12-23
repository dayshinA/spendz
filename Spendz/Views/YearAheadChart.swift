import Charts
import SwiftUI

/// What leaves in each month as bars, with the expensive months in orange.
struct YearAheadChart: View {
    @Environment(\.currency) private var currency
    let months: [YearAhead.Month]

    var body: some View {
        Chart(months) { month in
            BarMark(
                x: .value("Month", month.start, unit: .month),
                y: .value("Cost", month.total),
                width: .fixed(14)
            )
            .cornerRadius(7)
            .foregroundStyle(month.isExpensive ? AnyShapeStyle(.orange.gradient) : AnyShapeStyle(Color.accentColor.gradient))
            .accessibilityLabel(Text(month.start, format: .dateTime.month(.wide).year()))
            .accessibilityValue(Text(month.total, format: .money(in: currency)))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) {
                // One letter each, as 12 longer names don't fit.
                AxisValueLabel(format: .dateTime.month(.narrow), centered: true)
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisGridLine()
                AxisValueLabel(format: .money(in: currency).precision(.fractionLength(0)))
            }
        }
        .frame(height: 180)
        .padding(.vertical, 8)
    }
}
