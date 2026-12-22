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
                LabeledContent("Each month", value: progress.monthlyNeeded, format: .money(in: currency))
                LabeledContent("Reached by") {
                    if let date = progress.finishDate {
                        Text(date, format: .dateTime.day().month().year())
                    } else {
                        Text("Over 100 years")
                    }
                }
            }
        }
    }
}
