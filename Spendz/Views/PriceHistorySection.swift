import SwiftUI

/// Lists a payment's old prices, each with the day it changed.
struct PriceHistorySection: View {
    @Environment(\.currency) private var currency
    let history: [PriceChange]

    var body: some View {
        Section("Price history") {
            ForEach(history) { change in
                LabeledContent {
                    Text(change.oldAmount, format: .money(in: currency))
                        .monospacedDigit()
                } label: {
                    Text("Until \(change.changedAt, format: .dateTime.day().month().year())")
                    Text(change.oldFrequency.title)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

#Preview {
    Form {
        PriceHistorySection(history: [
            PriceChange(oldAmount: 10.99, oldFrequency: .monthly, changedAt: .now),
            PriceChange(oldAmount: 9.99, oldFrequency: .monthly, changedAt: .now.addingTimeInterval(-31_536_000)),
        ])
    }
}
