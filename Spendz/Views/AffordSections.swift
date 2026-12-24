import SwiftUI

/// Sets a price, either regular or one-off, against the user's money.
struct AffordSections: View {
    @Environment(\.currency) private var currency
    let calculator: Calculator

    @State private var priceText = ""
    @State private var isRegular = true
    @State private var frequency = PaymentFrequency.monthly

    var body: some View {
        Section("Can I afford it?") {
            Picker("Kind of price", selection: $isRegular) {
                Text("Regular").tag(true)
                Text("One-off").tag(false)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            AmountField("Price", text: $priceText)
            if isRegular {
                Picker("Frequency", selection: $frequency) {
                    ForEach(PaymentFrequency.allCases) { Text($0.title) }
                }
            }
        }
        if let price = AmountParser.parse(priceText) {
            if isRegular {
                if let now = calculator.now, let after = calculator.adding(price, frequency) {
                    Section {
                        OutlookRows(now: now, after: after)
                    } header: {
                        Text("With this payment")
                            .explained(by: .newPayment(price, frequency, now: now, after: after, currency: currency))
                    }
                }
            } else {
                oneOff(calculator.buying(price))
            }
        }
    }

    @ViewBuilder
    private func oneOff(_ result: OneOffPrice) -> some View {
        if let left = result.leftUntilPayday, let payday = result.nextPayday {
            Section {
                LabeledContent("Left after everyday spending", value: left, format: .money(in: currency))
                    .explained(by: .beforePayday(result))
                if left >= result.price {
                    Label(
                        "It fits, with \(left - result.price, format: .money(in: currency)) to spare.",
                        systemImage: "checkmark.circle.fill"
                    )
                    .foregroundStyle(.green)
                } else {
                    Label(
                        "It's \(result.price - left, format: .money(in: currency)) more than you have left.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(.orange)
                }
            } header: {
                Text("Before payday")
            } footer: {
                Text("From one main pay to the next, on \(payday, format: .dateTime.day().month(.wide)), after your payments too. It's an estimate, not your bank balance, and money for your goals isn't taken off.")
            }
        } else if calculator.now != nil {
            Section {} footer: {
                Text("Set the payday of your main pay on Home to compare this with what's left until then.")
            }
        }
        if let now = calculator.now, result.fits != true {
            Section {
                if let months = result.monthsToSave {
                    LabeledContent("Time to save for it") { Text("^[\(months) month](inflect: true)") }
                        .explained(by: .timeToSave(result.price, ableToSave: now.ableToSave.monthly, months: months))
                } else {
                    LabeledContent("Time to save for it") { Text("Nothing left to save") }
                }
            } footer: {
                Text("If everything you're able to save each month went towards it.")
            }
        }
    }
}
