import SwiftUI

/// A large amount with fainter pence, so the pounds stand out.
struct AmountText: View {
    @Environment(\.currency) private var currency
    @ScaledMetric(relativeTo: .largeTitle) private var size = 44
    let amount: Decimal

    init(_ amount: Decimal) {
        self.amount = amount
    }

    var body: some View {
        Text(styled)
            .font(.system(size: size, weight: .bold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText())
            .animation(.snappy, value: amount)
    }

    private var styled: AttributedString {
        var text = amount.formatted(.money(in: currency).attributed)
        for run in text.runs where run.numberPart == .fraction || run.numberSymbol == .decimalSeparator {
            text[run.range].swiftUI.font = .system(size: size * 0.6, weight: .semibold, design: .rounded)
        }
        return text
    }
}
