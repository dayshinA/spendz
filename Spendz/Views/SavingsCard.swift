import SwiftUI

/// What is saved towards every goal together, or an invitation to start one. Opens the goals.
struct SavingsCard: View {
    @Environment(\.currency) private var currency
    let goals: [SavingsGoal]
    let today: Date

    var body: some View {
        NavigationLink {
            SavingsGoalsView(today: today)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconTile(systemImage: "target", color: .green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Savings goals")
                            .font(.headline)
                        summary
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.footnote.bold())
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                if !goals.isEmpty {
                    ProgressView(value: SavingsTotals(goals: goals).share)
                        .tint(.green)
                        .accessibilityHidden(true)
                }
            }
            .monospacedDigit()
            .card()
        }
        .buttonStyle(.plain)
    }

    private var summary: Text {
        guard !goals.isEmpty else { return Text("Save for something you want") }
        let totals = SavingsTotals(goals: goals)
        return Text("\(totals.saved, format: .money(in: currency)) of \(totals.target, format: .money(in: currency)) saved")
    }
}
