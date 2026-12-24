import SwiftUI

/// A large amount with fainter pence, so the pounds stand out.
struct AmountText: View {
    @Environment(\.currency) private var currency
    @ScaledMetric private var size: CGFloat
    let amount: Decimal

    init(_ amount: Decimal, size: CGFloat = 44) {
        self.amount = amount
        _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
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
