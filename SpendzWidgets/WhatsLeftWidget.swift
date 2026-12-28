import SwiftUI
import WidgetKit

/// What's left of the income each month and until payday, on the same purple as the top of Home.
struct WhatsLeftWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WhatsLeft", provider: SummaryProvider()) { entry in
            WidgetContent(entry: entry, link: .home) { summary in
                WhatsLeftWidgetView(summary: summary)
            } background: {
                BrandBackground()
            }
            .foregroundStyle(.white)
        }
        .configurationDisplayName("What's left")
        .description("What's left of your income after your payments.")
        .supportedFamilies([.systemSmall])
    }
}

private struct WhatsLeftWidgetView: View {
    @Environment(\.currency) private var currency
    let summary: WidgetSummary

    var body: some View {
        if let left = summary.whatsLeft {
            VStack(alignment: .leading, spacing: 2) {
                Text("Left each month")
                    .font(.subheadline.weight(.semibold))
                    .widgetAccentable()
                AmountText(left.monthly, size: 32)
                    .privacySensitive()
                ShareBar(share: left.committedShare, fill: .white)
                    .background(.white.opacity(0.2), in: .capsule)
                    .padding(.top, 4)
                Spacer(minLength: 0)
                if let untilPayday = summary.untilPayday {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(untilPayday.amount, format: .money(in: currency))
                            .font(.headline)
                            .privacySensitive()
                        Text("until payday, \(untilPayday.nextPayday, format: .dateTime.day().month())")
                            .font(.caption)
                            .opacity(0.85)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
            }
        } else {
            WidgetMessage(title: "What's left", text: "Add your income in Spendz to see it here.")
        }
    }
}

#Preview(as: .systemSmall) {
    WhatsLeftWidget()
} timeline: {
    SummaryEntry.sample
    SummaryEntry(date: .now, summary: nil)
}
