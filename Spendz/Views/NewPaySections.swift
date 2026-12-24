import SwiftUI

/// Shows a month with a different amount for one of the regular incomes.
struct NewPaySections: View {
    @Environment(\.currency) private var currency
    let calculator: Calculator

    @State private var chosenID: UUID?
    @State private var payText = ""

    private var regular: [Income] {
        calculator.incomes.filter(\.isRegular).sorted { $0.name < $1.name }
    }

    private var income: Income? {
        regular.first { $0.id == chosenID } ?? calculator.incomes.mainPay ?? regular.first
    }

    var body: some View {
        if let income {
            Section {
                if regular.count > 1 {
                    Picker("Income", selection: Binding { income.id } set: { chosenID = $0 }) {
                        ForEach(regular) { Text($0.name).tag($0.id) }
                    }
                }
                AmountField("New amount", text: $payText)
                LabeledContent("Paid") { Text(income.schedule.title) }
            } header: {
                Text("What if my pay changes?")
            } footer: {
                Text("What you'd get each time, after tax.")
            }
            if let amount = AmountParser.parse(payText),
               let now = calculator.now, let after = calculator.changing(income, to: amount) {
                Section {
                    ChangeRow(
                        title: "Income used by payments",
                        now: percent(now.whatsLeft.committedShare), after: percent(after.whatsLeft.committedShare)
                    )
                    OutlookRows(now: now, after: after)
                } header: {
                    Text("On the new pay")
                        .explained(by: .newPay(
                            amount, for: income, calculator: calculator, after: after, currency: currency
                        ))
                }
            }
        }
    }

    private func percent(_ share: Double) -> String {
        share.formatted(.percent.precision(.fractionLength(0)))
    }
}
