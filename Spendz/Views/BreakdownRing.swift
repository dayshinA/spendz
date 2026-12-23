import Charts
import SwiftUI

/// Each part of a total as a ring, in the colours of the rows below it, around the total.
struct BreakdownRing: View {
    struct Part: Identifiable {
        let id: String
        let amount: Decimal
        let color: Color
    }

    let title: LocalizedStringKey
    let total: Decimal
    let detail: Text?
    let parts: [Part]

    var body: some View {
        Chart(parts) { part in
            SectorMark(
                angle: .value("Amount", part.amount),
                innerRadius: .ratio(0.78),
                angularInset: 2
            )
            .cornerRadius(6)
            .foregroundStyle(part.color.gradient)
        }
        .accessibilityHidden(true)
        .frame(height: 250)
        .overlay {
            VStack(spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                AmountText(total)
                detail?
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            // The ring stays the same size, so larger text would run over it.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(maxWidth: 170)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
