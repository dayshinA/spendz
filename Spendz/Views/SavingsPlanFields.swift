import SwiftUI

/// Asks for a date or a monthly amount to save by.
struct SavingsPlanFields: View {
    /// A plan being typed in. Keeps both answers, so switching back loses nothing.
    struct Draft {
        enum Kind {
            case date, monthly
        }

        var kind = Kind.date
        var date: Date
        var monthlyText = ""

        /// Nil until there is an amount above zero.
        var plan: SavingsPlan? {
            switch kind {
            case .date: .by(date)
            case .monthly: AmountParser.parse(monthlyText).map { .monthly($0) }
            }
        }
    }

    @Binding var draft: Draft
    let earliestDate: Date

    var body: some View {
        Picker("Plan by", selection: $draft.kind) {
            Text("Date").tag(Draft.Kind.date)
            Text("Monthly amount").tag(Draft.Kind.monthly)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        switch draft.kind {
        case .date:
            DatePicker("Save it by", selection: $draft.date, in: earliestDate..., displayedComponents: .date)
        case .monthly:
            AmountField("Save each month", text: $draft.monthlyText)
        }
    }
}
