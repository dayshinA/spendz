import SwiftData
import SwiftUI

/// Sets the monthly income, or changes the existing one. Edits stay in the form until Save.
struct IncomeFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let income: Income?

    @State private var amountText: String
    @State private var saveFailed = false

    init(income: Income?) {
        self.income = income
        _amountText = State(initialValue: income.map { AmountParser.text(for: $0.monthlyAmount) } ?? "")
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Monthly income", text: $amountText)
                        .keyboardType(.decimalPad)
                } footer: {
                    Text("What you take home in a month, after tax.")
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
                        .disabled(amount == nil)
                }
            }
            .alert("Couldn't save the income", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func save() {
        guard let amount else { return }
        if let income {
            income.monthlyAmount = amount
            income.updatedAt = .now
        } else {
            modelContext.insert(Income(monthlyAmount: amount))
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
        .modelContainer(for: Income.self, inMemory: true)
}
