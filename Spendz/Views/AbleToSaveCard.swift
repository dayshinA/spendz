import SwiftUI

/// What the user can put aside each month, and whether that covers their goals.
struct AbleToSaveCard: View {
    @Environment(\.currency) private var currency
    let ableToSave: AbleToSave
    let everydaySpending: Decimal?
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconTile(systemImage: "banknote.fill", color: .accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Able to save each month")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(ableToSave.monthly, format: .money(in: currency))
                        .font(.title3.bold())
                }
            }
            .accessibilityElement(children: .combine)
            if let everydaySpending {
                Text("After payments and \(everydaySpending, format: .money(in: currency)) of everyday spending")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Button("Add everyday spending", systemImage: "plus.circle.fill", action: onEdit)
                    .font(.subheadline.weight(.semibold))
            }
            goals
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .monospacedDigit()
        .card()
    }

    @ViewBuilder
    private var goals: some View {
        if ableToSave.shortfall > 0 {
            warning("Your goals need \(ableToSave.goalsNeed, format: .money(in: currency)) a month, \(ableToSave.shortfall, format: .money(in: currency)) more than you can save.")
        } else if ableToSave.monthly < 0 {
            warning("Your payments and everyday spending are higher than your income.")
        } else if ableToSave.goalsNeed > 0 {
            Label(
                "Covers the \(ableToSave.goalsNeed, format: .money(in: currency)) a month your goals need",
                systemImage: "checkmark.circle.fill"
            )
            .font(.subheadline)
            .foregroundStyle(.green)
        }
        if ableToSave.alreadyFunded > 0 {
            Text("Payments linked to your goals already put aside \(ableToSave.alreadyFunded, format: .money(in: currency)) a month.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        if ableToSave.hasPastDateGoals {
            Text("Goals past their date aren't counted.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func warning(_ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(.orange)
    }
}
