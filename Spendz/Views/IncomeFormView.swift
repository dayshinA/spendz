import SwiftData
import SwiftUI

/// Adds an income, or changes or deletes an existing one. Edits stay in the form until Save.
struct IncomeFormView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var incomes: [Income]

    private let income: Income?

    @State private var name: String
    @State private var tag: IncomeTag
    @State private var isRegular: Bool
    @State private var amountText: String
    @State private var isUsualAmount: Bool
    @State private var receivedOn: Date
    @State private var schedule: PaySchedule
    @State private var paydayOfMonth: Int?
    @State private var knownPayday: Date?
    @State private var isMainPay: Bool
    @State private var paidInto: Account?
    @State private var saveFailed = false
    @State private var deleteFailed = false

    init(income: Income?) {
        self.income = income
        _name = State(initialValue: income?.name ?? "")
        _tag = State(initialValue: income?.tag ?? .work)
        _isRegular = State(initialValue: income?.isRegular ?? true)
        _amountText = State(initialValue: income.map { AmountParser.text(for: $0.amount) } ?? "")
        _isUsualAmount = State(initialValue: income?.isUsualAmount ?? false)
        _receivedOn = State(initialValue: income?.receivedOn ?? .now)
        _schedule = State(initialValue: income?.schedule ?? .monthly)
        _paydayOfMonth = State(initialValue: income?.paydayOfMonth)
        _knownPayday = State(initialValue: income?.knownPayday)
        _isMainPay = State(initialValue: income?.isMainPay ?? false)
        _paidInto = State(initialValue: income?.paidInto)
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    private var otherRegularIncomes: [Income] {
        incomes.filter { $0.isRegular && $0.id != income?.id }
    }

    private var hasKnownPayday: Binding<Bool> {
        Binding { knownPayday != nil } set: { knownPayday = $0 ? .now : nil }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Kind of income", selection: $isRegular) {
                        Text("Regular").tag(true)
                        Text("One-off").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    TextField("Name", text: $name)
                    Picker("Tag", selection: $tag) {
                        ForEach(IncomeTag.allCases) { Text($0.title) }
                    }
                } footer: {
                    Text("Without a name, the tag is used.")
                }
                if isRegular {
                    regularSections
                } else {
                    Section {
                        AmountField("Amount", text: $amountText)
                        DatePicker("Date", selection: $receivedOn, displayedComponents: .date)
                    } footer: {
                        Text("One-off money shows as extra in the month it arrives. It isn't part of what's left each month.")
                    }
                }
                AccountPicker(title: "Paid into", selection: $paidInto, kinds: [.current, .savings])
                if let income {
                    Section {
                        Button("Delete income", role: .destructive) { delete(income) }
                    }
                }
            }
            .screenBackground()
            .navigationTitle("Income")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.incomeForm)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(amount == nil)
                }
            }
            .failureAlert("Couldn't save the income", isPresented: $saveFailed)
            .failureAlert("Couldn't delete the income", isPresented: $deleteFailed)
        }
    }

    @ViewBuilder
    private var regularSections: some View {
        Section {
            Picker("How often you're paid", selection: $schedule) {
                ForEach(PaySchedule.allCases) { Text($0.title) }
            }
            AmountField(isUsualAmount ? "Usual amount" : "Amount", text: $amountText)
            if schedule != .monthly, let amount {
                LabeledContent(
                    "Monthly equivalent",
                    value: schedule.monthlyEquivalent(of: amount),
                    format: .money(in: currency)
                )
                .monospacedDigit()
                .explained(by: .monthlyPay(amount, schedule: schedule, currency: currency))
            }
            Toggle("The amount varies", isOn: $isUsualAmount)
        } footer: {
            if isUsualAmount {
                Text("Enter what you usually get each time, after tax. You can correct it whenever it changes.")
            } else {
                Text("What you get each time, after tax.")
            }
        }
        if schedule == .monthly {
            monthlyPaydaySection
        } else {
            knownPaydaySection
        }
        // An only regular income is always the main pay.
        if !otherRegularIncomes.isEmpty {
            Section {
                Toggle("Main pay", isOn: $isMainPay)
            } footer: {
                Text("Left until payday counts down to your main pay.")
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
        let saved = income ?? Income(amount: amount)
        if income == nil { modelContext.insert(saved) }
        let trimmedName = name.trimmed
        saved.name = trimmedName.isEmpty ? String(localized: tag.title) : trimmedName
        saved.tag = tag
        saved.amount = amount
        saved.receivedOn = isRegular ? nil : receivedOn
        saved.isUsualAmount = isRegular && isUsualAmount
        saved.schedule = isRegular ? schedule : .monthly
        // Only the payday that goes with the schedule is kept.
        saved.paydayOfMonth = isRegular && schedule == .monthly ? paydayOfMonth : nil
        saved.knownPayday = isRegular && schedule != .monthly ? knownPayday : nil
        saved.isMainPay = isRegular && (isMainPay || otherRegularIncomes.isEmpty)
        saved.paidInto = paidInto
        saved.updatedAt = .now
        if saved.isMainPay {
            for other in otherRegularIncomes where other.isMainPay {
                other.isMainPay = false
                other.updatedAt = .now
            }
        }
        do {
            try modelContext.saveOrRollback()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

#Preview {
    IncomeFormView(income: nil)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
