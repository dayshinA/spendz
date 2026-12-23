import SwiftUI

/// Says that a payment was cancelled or has ended, or names each of its flags. Empty when it has none.
struct PaymentFlagsView: View {
    let payment: Payment
    let today: Date

    var body: some View {
        if let cancelledAt = payment.cancelledAt {
            flag(
                Text("Cancelled \(cancelledAt, format: .dateTime.day().month().year())"),
                systemImage: "xmark.circle.fill"
            )
        } else if let endDate = payment.endDate, payment.hasEnded(on: today) {
            flag(
                Text("Ended \(endDate, format: .dateTime.day().month().year())"),
                systemImage: "calendar.badge.checkmark"
            )
        } else {
            flags
        }
    }

    @ViewBuilder
    private var flags: some View {
        if payment.isCancelSoon {
            flag(Text("Cancel soon"), systemImage: "flag.fill")
        }
        if let trialEndDate = payment.trialEndDate {
            flag(
                Text("Trial ends \(trialEndDate, format: .dateTime.day().month())"),
                systemImage: "hourglass"
            )
        }
        if let endDate = payment.endDate {
            flag(
                Text("Ends on \(endDate, format: .dateTime.day().month().year())"),
                systemImage: "calendar"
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
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(.orange.opacity(0.15), in: .capsule)
        .padding(.top, 2)
    }
}
