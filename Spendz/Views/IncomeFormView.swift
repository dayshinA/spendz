import SwiftData
import SwiftUI

/// Sets the income, how often it is paid, everyday spending and payday, or changes the existing one. Edits stay in the form until Save.
struct IncomeFormView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let income: Income?

    @State private var amountText: String
    @State private var spendingText: String
    @State private var schedule: PaySchedule
    @State private var paydayOfMonth: Int?
    @State private var knownPayday: Date?
    @State private var saveFailed = false
    @State private var deleteFailed = false

    init(income: Income?) {
        self.income = income
        _amountText = State(initialValue: income.map { AmountParser.text(for: $0.amount) } ?? "")
        _spendingText = State(initialValue: income?.everydaySpending.map { AmountParser.text(for: $0) } ?? "")
        _schedule = State(initialValue: income?.schedule ?? .monthly)
        _paydayOfMonth = State(initialValue: income?.paydayOfMonth)
        _knownPayday = State(initialValue: income?.knownPayday)
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    private var everydaySpending: Decimal? {
        AmountParser.parse(spendingText)
    }

    private var isSpendingInvalid: Bool { !spendingText.isEmpty && everydaySpending == nil }

    private var hasKnownPayday: Binding<Bool> {
        Binding { knownPayday != nil } set: { knownPayday = $0 ? .now : nil }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("How often you're paid", selection: $schedule) {
                        ForEach(PaySchedule.allCases) { Text($0.title) }
                    }
                    amountField("Take-home pay", text: $amountText)
                    if schedule != .monthly, let amount {
                        LabeledContent(
                            "Monthly equivalent",
                            value: schedule.monthlyEquivalent(of: amount),
                            format: .money(in: currency)
                        )
                        .monospacedDigit()
                    }
                } footer: {
                    Text("What you get each time you're paid, after tax.")
                }
                Section {
                    amountField("Everyday spending", text: $spendingText)
                } footer: {
                    Text("Optional. Roughly what you spend in a month on food, travel and going out. Leave out anything already in your payments.")
                }
                if schedule == .monthly {
                    monthlyPaydaySection
                } else {
                    knownPaydaySection
                }
                if let income {
                    Section {
                        Button("Delete income", role: .destructive) { delete(income) }
                    }
                }
            }
            .screenBackground()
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

    private var monthlyPaydaySection: some View {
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
    }

    private var knownPaydaySection: some View {
        Section {
            Toggle("Set a payday", isOn: hasKnownPayday)
            if let knownPayday {
                DatePicker(
                    "Payday",
                    selection: Binding { knownPayday } set: { self.knownPayday = $0 },
                    displayedComponents: .date
                )
            }
        } footer: {
            Text("Pick any day you're paid, past or future. Spendz counts the others from it.")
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
        // Only the payday that goes with the schedule is kept.
        let paydayOfMonth = schedule == .monthly ? paydayOfMonth : nil
        let knownPayday = schedule == .monthly ? nil : knownPayday
        if let income {
            income.amount = amount
            income.schedule = schedule
            income.paydayOfMonth = paydayOfMonth
            income.knownPayday = knownPayday
            income.everydaySpending = everydaySpending
            income.updatedAt = .now
        } else {
            modelContext.insert(Income(
                amount: amount,
                schedule: schedule,
                paydayOfMonth: paydayOfMonth,
                knownPayday: knownPayday,
                everydaySpending: everydaySpending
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
