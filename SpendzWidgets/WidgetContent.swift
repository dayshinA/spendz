import SwiftUI
import WidgetKit

/// What every widget shares: its background and font, the user's currency, and what a tap opens.
/// Before the setup there are no figures, so it asks the user to open the app.
struct WidgetContent<Content: View, Background: View>: View {
    let entry: SummaryEntry
    let link: WidgetLink
    @ViewBuilder let content: (WidgetSummary) -> Content
    @ViewBuilder let background: () -> Background

    var body: some View {
        Group {
            if let summary = entry.summary {
                content(summary)
                    .environment(\.currency, summary.currency)
            } else {
                WidgetMessage(title: "Spendz", text: "Open Spendz to get started.")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .fontDesign(.rounded)
        .monospacedDigit()
        .widgetURL(link.url)
        .containerBackground(for: .widget, content: background)
    }
}

/// Says what the user has to add before a widget has a figure to show.
struct WidgetMessage: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .widgetAccentable()
            Text(text)
                .font(.footnote)
                .opacity(0.8)
        }
    }
}
