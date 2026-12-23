import SwiftUI

/// Corrects a payment found in a statement. Changes apply straight away, as nothing is saved until it is added.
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
                    ForEach(PaymentFrequency.allCases) { Text($0.title) }
                }
                DatePicker("Payment date", selection: $payment.paymentDate, displayedComponents: .date)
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
        .navigationBarBackButtonHidden(isNameEmpty || AmountParser.parse(amountText) == nil)
        .onChange(of: amountText) {
            if let amount = AmountParser.parse(amountText) { payment.amount = amount }
        }
    }
}
