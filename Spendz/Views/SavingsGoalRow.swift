import SwiftUI

/// A goal's name, how much is saved and what it still needs each month.
struct SavingsGoalRow: View {
    @Environment(\.currency) private var currency
    let goal: SavingsGoal
    let today: Date

    var body: some View {
        let progress = SavingsProgress(goal: goal, from: today)

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(goal.name)
                    .font(.headline)
                Spacer()
                Text(progress.share, format: .percent.precision(.fractionLength(0)).rounded(rule: .down))
                    .font(.headline)
            }
            ProgressView(value: progress.share)
                .tint(.green)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(goal.saved, format: .money(in: currency)) of \(goal.target, format: .money(in: currency))")
                status(progress)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func status(_ progress: SavingsProgress) -> Text {
        if progress.isReached {
            Text("Goal reached")
        } else if progress.isPastDate {
            Text("Its date has passed")
        } else {
            Text("\(progress.monthlyNeeded, format: .money(in: currency)) a month")
        }
    }
}
