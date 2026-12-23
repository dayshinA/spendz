import SwiftUI

/// A payment with a line of detail and an amount for a whole year.
/// The amount moves below the name at the largest text sizes.
struct YearlyAmountRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let payment: Payment
    let detail: Text
    let amount: Text

    var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            IconTile(category: payment.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.name)
                    .font(.headline)
                detail
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: isStacked ? .leading : .trailing, spacing: 2) {
                amount
                    .font(.headline)
                Text("a year")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
