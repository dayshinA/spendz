import Charts
import SwiftUI

/// The balance at the end of each day until payday, with the lowest day marked and a line at zero if it goes below.
struct PaydayForecastChart: View {
    @Environment(\.currency) private var currency
    let forecast: PaydayForecast

    var body: some View {
        let color: Color = forecast.shortfall > 0 ? .red : .accentColor

        Chart {
            ForEach(forecast.days) { day in
                LineMark(x: .value("Day", day.date, unit: .day), y: .value("Balance", day.balance))
                    .interpolationMethod(.stepCenter)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(color)
                    .accessibilityLabel(Text(day.date, format: .dateTime.day().month(.wide)))
                    .accessibilityValue(Text(day.balance, format: .money(in: currency)))
            }
            PointMark(
                x: .value("Day", forecast.lowest.date, unit: .day),
                y: .value("Balance", forecast.lowest.balance)
            )
            .symbolSize(90)
            .foregroundStyle(color)
            // The line already reads it out.
            .accessibilityHidden(true)
            if forecast.shortfall > 0 {
                RuleMark(y: .value("Nothing left", 0))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisValueLabel(format: .dateTime.day().month())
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
