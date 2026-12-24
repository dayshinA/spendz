import SwiftUI

/// What can be saved each month, above what is saved towards every goal together. Each line opens its own screen.
struct SavingsCard: View {
    @Environment(\.currency) private var currency
    @ScaledMetric private var ringSize = 42
    /// Nil without a regular income.
    let ableToSave: AbleToSave?
    let goals: [SavingsGoal]
    let today: Date

    var body: some View {
        VStack(spacing: 0) {
            if let ableToSave {
                NavigationLink {
                    AbleToSaveView(today: today)
                } label: {
                    line {
                        IconTile(systemImage: "banknote.fill", color: .balanceTop)
                    } text: {
                        Text("Able to save")
                            .font(.headline)
                        status(of: ableToSave)
                            .font(.subheadline)
                    } trailing: {
                        Text(ableToSave.monthly, format: .money(in: currency))
                            .font(.headline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                Divider()
            }
            NavigationLink {
                SavingsGoalsView(today: today)
            } label: {
                line {
                    goalsIcon
                } text: {
                    Text("Savings goals")
                        .font(.headline)
                    summary
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } trailing: {
                    EmptyView()
                }
            }
        }
        .buttonStyle(.plain)
        .monospacedDigit()
        .padding(.horizontal, 18)
        .padding(.vertical, 4)
        .card(padding: 0)
    }

    private func line(
        @ViewBuilder icon: () -> some View,
        @ViewBuilder text: () -> some View,
        @ViewBuilder trailing: () -> some View
    ) -> some View {
        HStack(spacing: 12) {
            icon()
            VStack(alignment: .leading, spacing: 2) { text() }
                .frame(maxWidth: .infinity, alignment: .leading)
            trailing()
            Image(systemName: "chevron.forward")
                .font(.footnote.bold())
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 14)
        // Makes the gap in the middle tappable in a plain button.
        .contentShape(.rect)
    }

    /// The most pressing thing to know. `AbleToSaveView` has the rest.
    private func status(of ableToSave: AbleToSave) -> some View {
        if ableToSave.shortfall > 0 {
            Text("\(ableToSave.shortfall, format: .money(in: currency)) short for your goals")
                .foregroundStyle(.orange)
        } else if ableToSave.monthly < 0 {
            Text("Spending more than your income")
                .foregroundStyle(.orange)
        } else if ableToSave.goalsNeed > 0 {
            Text("Covers your goals")
                .foregroundStyle(.green)
        } else {
            Text("Each month")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var goalsIcon: some View {
        if goals.isEmpty {
            IconTile(systemImage: "target", color: .green)
        } else {
            ProgressRing(value: SavingsTotals(goals: goals).share, lineWidth: 6) {
                Image(systemName: "target")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
            }
            .frame(width: ringSize, height: ringSize)
            .accessibilityHidden(true)
        }
    }

    private var summary: Text {
        guard !goals.isEmpty else { return Text("Save for something you want") }
        let totals = SavingsTotals(goals: goals)
        return Text("\(totals.saved, format: .money(in: currency)) of \(totals.target, format: .money(in: currency)) saved")
    }
}
