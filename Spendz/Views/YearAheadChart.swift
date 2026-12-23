import Charts
import SwiftUI

/// What leaves in each month as bars, orange when expensive and red when tight, with the income as a dashed line.
struct YearAheadChart: View {
    @Environment(\.currency) private var currency
    let months: [YearAhead.Month]

    var body: some View {
        Chart {
            ForEach(months) { month in
                BarMark(
                    x: .value("Month", month.start, unit: .month),
                    y: .value("Cost", month.total),
                    width: .fixed(14)
                )
                .cornerRadius(7)
                .foregroundStyle(color(of: month).gradient)
                .accessibilityLabel(Text(month.start, format: .dateTime.month(.wide).year()))
                .accessibilityValue(Text(month.total, format: .money(in: currency)))
            }
            ForEach(months) { month in
                if let income = month.income {
                    LineMark(x: .value("Month", month.start, unit: .month), y: .value("Income", income))
                        .interpolationMethod(.stepCenter)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                        .foregroundStyle(.green)
                        // Each month's row says what is left.
                        .accessibilityHidden(true)
                }
            }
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

    private func color(of month: YearAhead.Month) -> Color {
        if month.isTight { .red } else if month.isExpensive { .orange } else { .accentColor }
    }
}
