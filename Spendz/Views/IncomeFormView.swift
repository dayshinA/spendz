import SwiftData
import SwiftUI

/// Sets the monthly income, everyday spending and payday, or changes the existing one. Edits stay in the form until Save.
struct IncomeFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let income: Income?

    @State private var amountText: String
    @State private var spendingText: String
    @State private var paydayOfMonth: Int?
    @State private var saveFailed = false
    @State private var deleteFailed = false

    init(income: Income?) {
        self.income = income
        _amountText = State(initialValue: income.map { AmountParser.text(for: $0.monthlyAmount) } ?? "")
        _spendingText = State(initialValue: income?.everydaySpending.map { AmountParser.text(for: $0) } ?? "")
        _paydayOfMonth = State(initialValue: income?.paydayOfMonth)
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    private var everydaySpending: Decimal? {
        AmountParser.parse(spendingText)
    }

    private var isSpendingInvalid: Bool { !spendingText.isEmpty && everydaySpending == nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    amountField("Monthly income", text: $amountText)
                } footer: {
                    Text("What you take home in a month, after tax.")
                }
                Section {
                    amountField("Everyday spending", text: $spendingText)
                } footer: {
                    Text("Optional. Roughly what you spend in a month on food, travel and going out. Leave out anything already in your payments.")
                }
                Section {
                    Picker("Payday", selection: $paydayOfMonth) {
                        Text("Not set").tag(nil as Int?)
                        ForEach(1...31, id: \.self) { day in
                            Text("Day \(day)").tag(day)
                        }
                    }
                } footer: {
                    Text("The day of the month you're paid. If a month is too short, its last day is used.")
                }
                if let income {
                    Section {
                        Button("Delete income", role: .destructive) { delete(income) }
                    }
                }
            }
            .navigationTitle("Income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(amount == nil || isSpendingInvalid)
                }
            }
            .alert("Couldn't save the income", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
            .alert("Couldn't delete the income", isPresented: $deleteFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    /// Keeps the field's name on screen once it is filled in.
    private func amountField(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField(title, text: text)
                .multilineTextAlignment(.trailing)
                .keyboardType(.decimalPad)
        }
    }

    private func delete(_ income: Income) {
        do {
            try modelContext.deleteAndSave([income])
            dismiss()
        } catch {
            deleteFailed = true
        }
    }

    private func save() {
        guard let amount else { return }
        if let income {
            income.monthlyAmount = amount
            income.paydayOfMonth = paydayOfMonth
            income.everydaySpending = everydaySpending
            income.updatedAt = .now
        } else {
            modelContext.insert(Income(
                monthlyAmount: amount, paydayOfMonth: paydayOfMonth, everydaySpending: everydaySpending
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
    IncomeFormView(income: nil)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
