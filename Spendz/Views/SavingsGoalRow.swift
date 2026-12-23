import SwiftUI

/// A goal's name, how much is saved and what it still needs each month.
struct SavingsGoalRow: View {
    @Environment(\.currency) private var currency
    @ScaledMetric private var ringSize = 56
    let goal: SavingsGoal
    let today: Date

    var body: some View {
        let progress = SavingsProgress(goal: goal, from: today)

        HStack(spacing: 14) {
            ProgressRing(value: progress.share, lineWidth: 6) {
                Text(progress.share, format: .percent.precision(.fractionLength(0)).rounded(rule: .down))
                    .font(.caption.bold())
                    .minimumScaleFactor(0.6)
                    .padding(6)
            }
            .frame(width: ringSize, height: ringSize)
            // VoiceOver reads the goal's name before its percentage.
            .accessibilitySortPriority(-1)
            VStack(alignment: .leading, spacing: 2) {
                Text(goal.name)
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                Text("\(goal.saved, format: .money(in: currency)) of \(goal.target, format: .money(in: currency))")
                status(progress)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .padding(.vertical, 4)
        // Lines up with the name rather than the percentage in the ring.
        .alignmentGuide(.listRowSeparatorLeading) { _ in ringSize + 14 }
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
