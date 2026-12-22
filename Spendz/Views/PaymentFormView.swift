import SwiftData
import SwiftUI

/// Adds a new payment, or edits an existing one. Edits stay in the form until Save.
struct PaymentFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let payment: Payment?

    @State private var name: String
    // Kept as text: a value-bound field only updates on commit, and the decimal pad has no Return key.
    @State private var amountText: String
    @State private var frequency: PaymentFrequency
    @State private var paymentDate: Date
    @State private var type: PaymentType
    @State private var category: PaymentCategory
    @State private var account: String
    @State private var notes: String
    @State private var saveFailed = false

    init(payment: Payment? = nil) {
        self.payment = payment
        _name = State(initialValue: payment?.name ?? "")
        _amountText = State(initialValue: payment.map { AmountParser.text(for: $0.amount) } ?? "")
        _frequency = State(initialValue: payment?.frequency ?? .monthly)
        _paymentDate = State(initialValue: payment?.paymentDate ?? .now)
        _type = State(initialValue: payment?.type ?? .subscription)
        _category = State(initialValue: payment?.category ?? .other)
        _account = State(initialValue: payment?.account ?? "")
        _notes = State(initialValue: payment?.notes ?? "")
    }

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
            .navigationTitle(payment == nil ? "New payment" : "Edit payment")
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
        let trimmedAccount = account.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let payment {
            payment.name = trimmedName
            payment.amount = amount
            payment.frequency = frequency
            payment.paymentDate = paymentDate
            payment.type = type
            payment.category = category
            payment.account = trimmedAccount
            payment.notes = trimmedNotes
            payment.updatedAt = .now
        } else {
            modelContext.insert(Payment(
                name: trimmedName,
                amount: amount,
                frequency: frequency,
                paymentDate: paymentDate,
                type: type,
                category: category,
                account: trimmedAccount,
                notes: trimmedNotes
            ))
        }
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
