import SwiftData
import SwiftUI

struct PaymentFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name = ""
    // Kept as text: a value-bound field only updates on commit, and the decimal pad has no Return key.
    @State private var amountText = ""
    @State private var frequency = PaymentFrequency.monthly
    @State private var paymentDate = Date.now
    @State private var type = PaymentType.subscription
    @State private var category = PaymentCategory.other
    @State private var account = ""
    @State private var notes = ""
    @State private var saveFailed = false

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("Frequency", selection: $frequency) {
                        ForEach(PaymentFrequency.allCases) { Text($0.title) }
                    }
                    DatePicker("Payment date", selection: $paymentDate, displayedComponents: .date)
                }
                Section {
                    Picker("Type", selection: $type) {
                        ForEach(PaymentType.allCases) { Text($0.title) }
                    }
                    Picker("Category", selection: $category) {
                        ForEach(PaymentCategory.allCases) { Text($0.title) }
                    }
                    TextField("Account or card", text: $account)
                }
                Section {
                    TextField("Notes", text: $notes, axis: .vertical)
                }
            }
            .navigationTitle("New payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty || amount == nil)
                }
            }
            .alert("Couldn't save the payment", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func save() {
        guard let amount else { return }
        let payment = Payment(
            name: trimmedName,
            amount: amount,
            frequency: frequency,
            paymentDate: paymentDate,
            type: type,
            category: category,
            account: account.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(payment)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}

#Preview {
    PaymentFormView()
        .modelContainer(for: Payment.self, inMemory: true)
}
