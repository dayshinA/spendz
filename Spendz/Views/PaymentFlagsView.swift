import SwiftUI

/// Names each flag on a payment. Empty when it has none.
struct PaymentFlagsView: View {
    let payment: Payment

    var body: some View {
        if payment.isCancelSoon {
            flag(Text("Cancel soon"), systemImage: "flag.fill")
        }
        if let trialEndDate = payment.trialEndDate {
            flag(
                Text("Trial ends \(trialEndDate, format: .dateTime.day().month())"),
                systemImage: "hourglass"
            )
        }
    }

    /// Not a `Label`, as a list gives its icon a wide column.
    private func flag(_ title: Text, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .imageScale(.small)
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            title
        }
        .font(.subheadline)
    }
}
