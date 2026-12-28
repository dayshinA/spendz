import SwiftUI
import WidgetKit

/// The next payments to leave, and what everything due in the next 30 days comes to.
struct NextPaymentsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextPayments", provider: SummaryProvider()) { entry in
            WidgetContent(entry: entry, link: .upcoming) { summary in
                NextPaymentsWidgetView(summary: summary, today: entry.date)
            } background: {
                Color.surface
            }
        }
        .configurationDisplayName("Next payments")
        .description("What leaves your account next, and when.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct NextPaymentsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let summary: WidgetSummary
    let today: Date

    var body: some View {
        if summary.due.isEmpty {
            WidgetMessage(title: "Next payments", text: "Nothing to pay in the next \(WidgetSummary.daysAhead) days.")
        } else {
            // As many as there is room for, which depends on the phone and its text size.
            ViewThatFits(in: .vertical) {
                ForEach((1...8).reversed(), id: \.self) { payments(limit: $0) }
            }
        }
    }

    private func payments(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            ForEach(summary.due.prefix(limit)) {
                NextPaymentRow(due: $0, today: today, isCompact: family == .systemSmall)
            }
        }
    }

    private var header: some View {
        HStack {
            Text("Next payments")
                .font(.subheadline.weight(.semibold))
                .widgetAccentable()
            if family != .systemSmall {
                Spacer()
                DueTotal(amount: summary.dueTotal)
            }
        }
        .lineLimit(1)
    }
}

/// Beside the title, where there is room for it.
private struct DueTotal: View {
    @Environment(\.currency) private var currency
    let amount: Decimal

    var body: some View {
        Text("\(amount, format: .money(in: currency)) in \(WidgetSummary.daysAhead) days")
            .font(.caption)
            .foregroundStyle(.secondary)
            .privacySensitive()
    }
}

/// One payment: a line with its icon, or only its name, day and cost in the small widget.
private struct NextPaymentRow: View {
    @Environment(\.currency) private var currency
    @Environment(\.widgetRenderingMode) private var renderingMode
    let due: WidgetSummary.Due
    let today: Date
    let isCompact: Bool

    var body: some View {
        if isCompact {
            VStack(alignment: .leading, spacing: 0) {
                name
                HStack {
                    day
                    Spacer()
                    cost
                }
                .font(.caption)
            }
            .lineLimit(1)
        } else {
            HStack(spacing: 10) {
                icon
                VStack(alignment: .leading, spacing: 0) {
                    name
                    day.font(.caption)
                }
                Spacer()
                cost.font(.subheadline.weight(.semibold))
            }
            .lineLimit(1)
        }
    }

    private var name: some View {
        Text(due.name).font(.subheadline.weight(.semibold))
    }

    private var day: some View {
        Text(DueDay.title(for: due.id.date, today: today)).foregroundStyle(.secondary)
    }

    private var cost: some View {
        Text(due.cost, format: .money(in: currency)).privacySensitive()
    }

    @ViewBuilder
    private var icon: some View {
        if renderingMode == .fullColor {
            IconTile(category: due.category, size: 28)
        } else {
            // A tinted home screen paints the whole tile one colour, which would hide its symbol.
            Image(systemName: due.category.systemImage)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
        }
    }
}

#Preview(as: .systemMedium) {
    NextPaymentsWidget()
} timeline: {
    SummaryEntry.sample
    SummaryEntry(date: .now, summary: nil)
}
