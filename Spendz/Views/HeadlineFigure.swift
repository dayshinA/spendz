import SwiftUI

/// The main amount at the top of a list, with what it is above it and any detail below.
struct HeadlineFigure: View {
    let title: LocalizedStringKey
    let amount: Decimal
    var detail: Text?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            AmountText(amount)
            detail?
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
