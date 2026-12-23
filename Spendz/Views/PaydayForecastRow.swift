import SwiftUI

/// A day when payments leave or money arrives, and the balance it ends with.
struct PaydayForecastRow: View {
    @Environment(\.currency) private var currency
    let day: PaydayForecast.Day
    let today: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(DueDay.title(for: day.date, today: today))
                Spacer()
                Text("\(day.balance, format: .money(in: currency)) left")
                    .foregroundStyle(day.balance < 0 ? .red : .primary)
            }
            .font(.headline)
            Group {
                ForEach(day.payments) { item in
                    line(Text(item.payment.name), -item.payment.ownCost)
                }
                if day.moneyIn > 0 {
                    line(Text("Money in"), day.moneyIn)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func line(_ name: Text, _ amount: Decimal) -> some View {
        HStack {
            name
            Spacer()
            Text(amount, format: .money(in: currency).sign(strategy: .always()))
        }
    }
}
