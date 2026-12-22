import SwiftUI

/// What cutting every flagged payment would save. Opens the list of them.
struct FlaggedCard: View {
    @Environment(\.currency) private var currency
    let flagged: FlaggedPayments
    let today: Date

    var body: some View {
        NavigationLink {
            FlaggedPaymentsView(today: today)
        } label: {
            HStack(spacing: 12) {
                IconTile(systemImage: "flag.fill", color: .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Flagged payments")
                        .font(.headline)
                    Text("Cancel \(flagged.payments.count) to save \(flagged.saving.monthlyCost, format: .money(in: currency)) a month")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.footnote.bold())
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}
