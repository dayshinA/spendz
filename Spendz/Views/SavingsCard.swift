import SwiftUI

/// What is saved towards every goal together, or an invitation to start one. Opens the goals.
struct SavingsCard: View {
    @Environment(\.currency) private var currency
    @ScaledMetric private var ringSize = 48
    let goals: [SavingsGoal]
    let today: Date

    var body: some View {
        NavigationLink {
            SavingsGoalsView(today: today)
        } label: {
            HStack(spacing: 12) {
                if goals.isEmpty {
                    IconTile(systemImage: "target", color: .green)
                } else {
                    ProgressRing(value: SavingsTotals(goals: goals).share, lineWidth: 6) {
                        Image(systemName: "target")
                            .font(.headline)
                            .foregroundStyle(.green)
                    }
                    .frame(width: ringSize, height: ringSize)
                    .accessibilityHidden(true)
                }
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
            .monospacedDigit()
            .card()
        }
        .buttonStyle(.card)
    }

    private var summary: Text {
        guard !goals.isEmpty else { return Text("Save for something you want") }
        let totals = SavingsTotals(goals: goals)
        return Text("\(totals.saved, format: .money(in: currency)) of \(totals.target, format: .money(in: currency)) saved")
    }
}
