import SwiftUI

/// An income's name, amount, and how often or when it arrives.
struct IncomeRow: View {
    @Environment(\.currency) private var currency
    let income: Income
    let isMainPay: Bool

    var body: some View {
        HStack(spacing: 12) {
            IconTile(tag: income.tag)
            VStack(alignment: .leading, spacing: 2) {
                Text(income.name)
                    .font(.headline)
                if isMainPay {
                    Text("Main pay")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(income.amount, format: .money(in: currency))
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                timing
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(Color.primary)
        .monospacedDigit()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var timing: Text {
        if let receivedOn = income.receivedOn {
            Text(receivedOn, format: .dateTime.day().month().year())
        } else if income.isUsualAmount {
            Text("Usually, \(Text(income.schedule.title))")
        } else {
            Text(income.schedule.title)
        }
    }
}
