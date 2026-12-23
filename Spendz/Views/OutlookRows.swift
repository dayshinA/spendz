import SwiftUI

/// What a change does to a month, beside today's figures, and whether the savings goals still fit.
struct OutlookRows: View {
    @Environment(\.currency) private var currency
    let now: MonthOutlook
    let after: MonthOutlook

    var body: some View {
        ChangeRow(title: "Left each month", now: money(now.whatsLeft.monthly), after: money(after.whatsLeft.monthly))
        ChangeRow(
            title: "Able to save each month",
            now: money(now.ableToSave.monthly), after: money(after.ableToSave.monthly)
        )
        if after.ableToSave.monthly < 0 {
            warning("You'd be \(money(-after.ableToSave.monthly)) a month short after your payments and everyday spending.")
        } else if after.ableToSave.shortfall > 0 {
            warning("Your goals would be \(money(after.ableToSave.shortfall)) a month short.")
        } else if after.ableToSave.goalsNeed > 0 {
            Label("Still covers your savings goals", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }

    private func money(_ amount: Decimal) -> String {
        amount.formatted(.money(in: currency))
    }

    private func warning(_ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
    }
}

/// A figure after a change, with today's below it.
struct ChangeRow: View {
    let title: LocalizedStringKey
    let now: String
    let after: String

    var body: some View {
        LabeledContent(title) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(after)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Now \(now)")
                    .font(.footnote)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
