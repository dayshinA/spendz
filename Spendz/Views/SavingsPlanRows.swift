import SwiftUI

/// What a goal needs each month and when it will be reached.
struct SavingsPlanRows: View {
    @Environment(\.currency) private var currency
    let progress: SavingsProgress

    var body: some View {
        if progress.isReached {
            Label("Goal reached", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        } else {
            LabeledContent("Still to save", value: progress.remaining, format: .money(in: currency))
            if progress.isPastDate, let date = progress.finishDate {
                Label(
                    "Its date passed on \(date, format: .dateTime.day().month().year()).",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .foregroundStyle(.orange)
            } else {
                // The button goes with the side that Spendz worked out.
                let isByDate = if case .by = progress.plan { true } else { false }
                let monthly = LabeledContent("Each month", value: progress.monthlyNeeded, format: .money(in: currency))
                let finish = LabeledContent("Reached by") {
                    if let date = progress.finishDate {
                        Text(date, format: .dateTime.day().month().year())
                    } else {
                        Text("Over 100 years")
                    }
                }
                if isByDate {
                    monthly.explained(by: .plan(progress, currency: currency))
                    finish
                } else {
                    monthly
                    finish.explained(by: .plan(progress, currency: currency))
                }
            }
        }
    }
}
