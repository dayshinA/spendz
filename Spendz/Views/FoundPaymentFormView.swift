import SwiftUI

/// Corrects a payment found in a statement or a screenshot, and fills in what is missing. Changes apply straight away, as nothing is saved until it is added.
struct FoundPaymentFormView: View {
    @Binding var payment: FoundPayment
    @State private var amountText: String

    init(payment: Binding<FoundPayment>) {
        _payment = payment
        _amountText = State(initialValue: AmountParser.text(for: payment.wrappedValue.amount))
    }

    private var isNameEmpty: Bool {
        payment.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("Name") {
                    TextField("Name", text: $payment.name)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Amount") {
                    TextField("Amount", text: $amountText)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                Picker("Frequency", selection: $payment.frequency) {
                    if payment.frequency == nil {
                        Text("Choose").tag(nil as PaymentFrequency?)
                    }
                    ForEach(PaymentFrequency.allCases) { Text($0.title).tag($0 as PaymentFrequency?) }
                }
                if let date = Binding($payment.paymentDate) {
                    DatePicker("Payment date", selection: date, displayedComponents: .date)
                } else {
                    LabeledContent("Payment date") {
                        Button("Add date") { payment.paymentDate = Calendar.current.startOfDay(for: .now) }
                    }
                }
            } footer: {
                if isNameEmpty || AmountParser.parse(amountText) == nil {
                    Text("Enter a name and an amount above zero.")
                        .foregroundStyle(.red)
                }
            }
            Section {
                Picker("Type", selection: $payment.type) {
                    ForEach(PaymentType.allCases) { Text($0.title) }
                }
                Picker("Category", selection: $payment.category) {
                    ForEach(PaymentCategory.allCases) { Text($0.title) }
                }
            }
        }
        .screenBackground()
        .navigationTitle("Correct payment")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.correctPayment)
        .navigationBarBackButtonHidden(isNameEmpty || AmountParser.parse(amountText) == nil)
        .onChange(of: amountText) {
            if let amount = AmountParser.parse(amountText) { payment.amount = amount }
        }
    }
}
