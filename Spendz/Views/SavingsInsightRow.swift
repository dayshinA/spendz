import SwiftUI

/// Whether a goal is on track, when it will be reached, and how much sooner cancelling would get there.
struct SavingsInsightRow: View {
    @Environment(\.currency) private var currency
    let name: String
    let insight: SavingsInsight

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(name)
                    .font(.headline)
                Spacer()
                status
                    .font(.subheadline.weight(.semibold))
            }
            if insight.status != .reached {
                VStack(alignment: .leading, spacing: 2) {
                    if let pace = insight.monthlyPace {
                        if pace < 0 {
                            Text("Taking out \(-pace, format: .money(in: currency)) a month")
                        } else {
                            Text("Saving \(pace, format: .money(in: currency)) a month")
                        }
                    }
                    finish
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                if let cancelling {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Image(systemName: "flag.fill")
                            .foregroundStyle(.orange)
                            .accessibilityHidden(true)
                        cancelling
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding(.vertical, 4)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .accessibilityElement(children: .combine)
    }

    private var status: some View {
        let (title, icon, color): (LocalizedStringKey, String, Color) = switch insight.status {
        case .onTrack: ("On track", "checkmark.circle.fill", .green)
        case .behind: ("Behind", "exclamationmark.triangle.fill", .orange)
        case .reached: ("Goal reached", "checkmark.circle.fill", .green)
        case .pastDate: ("Date passed", "exclamationmark.triangle.fill", .orange)
        case .tooSoon: ("Too soon to tell", "clock.fill", .secondary)
        }
        // Not a Label, as a list gives its icon a wide column.
        return HStack(spacing: 4) {
            Image(systemName: icon)
                .accessibilityHidden(true)
            Text(title)
        }
        .foregroundStyle(color)
    }

    private var finish: Text {
        guard let date = insight.expectedFinish else { return Text("No finish date at this pace") }
        let day = Text(date, format: .dateTime.day().month().year())
        return insight.status == .tooSoon ? Text("Planned for \(day)") : Text("Expected by \(day)")
    }

    /// Nil when cancelling the flagged payments makes no difference.
    private var cancelling: Text? {
        guard let date = insight.finishAfterCancelling else { return nil }
        guard let months = insight.monthsSooner else {
            let day = Text(date, format: .dateTime.day().month().year())
            return Text("By \(day) if you cancel your flagged payments")
        }
        guard months > 0 else { return nil }
        return Text("^[\(months) month](inflect: true) sooner if you cancel your flagged payments")
    }
}

#Preview {
    let goal = SavingsGoal(name: "Holiday", target: 600, plan: .monthly(50))
    List {
        SavingsInsightRow(name: goal.name, insight: SavingsInsight(goal: goal, extraMonthly: 30, from: .now))
    }
}
