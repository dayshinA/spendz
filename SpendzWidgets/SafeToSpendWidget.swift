import SwiftUI
import WidgetKit

/// What the current accounts can spare until payday, with a warning when one of them will run short.
struct SafeToSpendWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SafeToSpend", provider: SummaryProvider()) { entry in
            WidgetContent(entry: entry, link: .home) { summary in
                SafeToSpendWidgetView(summary: summary, today: entry.date)
            } background: {
                Color.surface
            }
        }
        .configurationDisplayName("Safe to spend")
        .description("What your accounts can spare until payday.")
        .supportedFamilies([.systemSmall])
    }
}

private struct SafeToSpendWidgetView: View {
    @Environment(\.currency) private var currency
    let summary: WidgetSummary
    let today: Date

    var body: some View {
        if let safe = summary.safeToSpend {
            VStack(alignment: .leading, spacing: 2) {
                Text("Safe to spend")
                    .font(.subheadline.weight(.semibold))
                    .widgetAccentable()
                AmountText(safe.amount, size: 32)
                    .foregroundStyle(safe.amount < 0 ? .red : .primary)
                    .privacySensitive()
                Text("Estimate until \(safe.nextPayday, format: .dateTime.day().month())")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if let short = summary.short {
                    warning(short)
                }
            }
        } else if summary.hasBalance {
            WidgetMessage(title: "Safe to spend", text: "Add your payday in Spendz to see it here.")
        } else {
            WidgetMessage(title: "Safe to spend", text: "Add an account balance in Spendz to see it here.")
        }
    }

    private func warning(_ short: WidgetSummary.Short) -> some View {
        let amount = short.amount.formatted(.money(in: currency))
        let day = DueDay.phrase(for: short.date, today: today)
        return Text("\(short.accountName) will be \(amount) short \(day)")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.orange)
            .lineLimit(3)
            .minimumScaleFactor(0.8)
            .privacySensitive()
    }
}

#Preview(as: .systemSmall) {
    SafeToSpendWidget()
} timeline: {
    SummaryEntry.sample
    SummaryEntry(date: .now, summary: nil)
}
