import SwiftData
import SwiftUI

/// Adds a new payment, or edits an existing one. Edits stay in the form until Save.
struct PaymentFormView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Account.name) private var accounts: [Account]

    private let payment: Payment?

    @State private var name: String
    // Kept as text: a value-bound field only updates on commit, and the decimal pad has no Return key.
    @State private var amountText: String
    @State private var frequency: PaymentFrequency
    @State private var paymentDate: Date
    @State private var type: PaymentType
    @State private var category: PaymentCategory
    @State private var account: Account?
    @State private var isAddingAccount = false
    @State private var notes: String
    @State private var isCancelSoon: Bool
    @State private var trialEndDate: Date?
    @State private var cancelLinkText: String
    @State private var hasReminder: Bool
    @State private var saveFailed = false

    init(payment: Payment? = nil) {
        self.payment = payment
        _name = State(initialValue: payment?.name ?? "")
        _amountText = State(initialValue: payment.map { AmountParser.text(for: $0.amount) } ?? "")
        _frequency = State(initialValue: payment?.frequency ?? .monthly)
        _paymentDate = State(initialValue: payment?.paymentDate ?? .now)
        _type = State(initialValue: payment?.type ?? .subscription)
        _category = State(initialValue: payment?.category ?? .other)
        _account = State(initialValue: payment?.paidFrom)
        _notes = State(initialValue: payment?.notes ?? "")
        _isCancelSoon = State(initialValue: payment?.isCancelSoon ?? false)
        _trialEndDate = State(initialValue: payment?.trialEndDate)
        _cancelLinkText = State(initialValue: payment?.cancelURL?.absoluteString ?? "")
        _hasReminder = State(initialValue: payment?.hasReminder ?? false)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    private var isFlagged: Bool { isCancelSoon || trialEndDate != nil }

    private var trimmedCancelLink: String {
        cancelLinkText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var cancelURL: URL? { CancelLink.parse(trimmedCancelLink) }

    private var isCancelLinkInvalid: Bool { !trimmedCancelLink.isEmpty && cancelURL == nil }

    private var isFreeTrial: Binding<Bool> {
        // The first payment usually leaves when the trial ends, so its date is the likeliest one.
        Binding { trialEndDate != nil } set: {
            trialEndDate = $0 ? paymentDate : nil
            // A forgotten trial is the one that costs money, so its reminder starts on.
            if $0 { hasReminder = true }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    labeledField("Name", text: $name)
                    labeledField("Amount", text: $amountText)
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
                }
                Section {
                    Picker("Account", selection: $account) {
                        Text("Not set").tag(nil as Account?)
                        ForEach(accounts) { Text($0.name).tag($0 as Account?) }
                    }
                    Button("Add account", systemImage: "plus") { isAddingAccount = true }
                        .accountNameAlert(isPresented: $isAddingAccount) { account = $0 }
                }
                Section {
                    TextField("Notes", text: $notes, axis: .vertical)
                }
                flagsSection
                ReminderSection(isOn: $hasReminder)
            }
            .navigationTitle(payment == nil ? "New payment" : "Edit payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty || amount == nil || isCancelLinkInvalid)
                }
            }
            .alert("Couldn't save the payment", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    /// Keeps the field's name on screen once it is filled in.
    private func labeledField(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField(title, text: text)
                .multilineTextAlignment(.trailing)
        }
    }

    private var flagsSection: some View {
        Section {
            Toggle("Cancel soon", isOn: $isCancelSoon)
            Toggle("Free trial", isOn: isFreeTrial)
            if let trialEndDate {
                DatePicker(
                    "Trial ends on",
                    selection: Binding { trialEndDate } set: { self.trialEndDate = $0 },
                    displayedComponents: .date
                )
            }
            if isFlagged || isCancelLinkInvalid {
                TextField("Cancel page link", text: $cancelLinkText)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            if isFlagged, let amount {
                let saving = PaymentTotals(amount: amount, frequency: frequency)
                LabeledContent("Monthly saving", value: saving.monthlyCost, format: .money(in: currency))
                LabeledContent("Yearly saving", value: saving.yearlyCost, format: .money(in: currency))
            }
        } header: {
            Text("Flags")
        } footer: {
            if isCancelLinkInvalid {
                Text("Enter a web address, such as example.com/cancel.")
                    .foregroundStyle(.red)
            } else if isFlagged {
                Text("Spendz can't cancel a payment for you. Only the company or your bank can.")
            }
        }
        .monospacedDigit()
    }

    private func save() {
        guard let amount else { return }
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let payment {
            payment.name = trimmedName
            payment.changePrice(to: amount, frequency: frequency)
            payment.paymentDate = paymentDate
            payment.type = type
            payment.category = category
            payment.paidFrom = account
            payment.notes = trimmedNotes
            payment.isCancelSoon = isCancelSoon
            payment.trialEndDate = trialEndDate
            payment.cancelURL = cancelURL
            payment.hasReminder = hasReminder
            payment.updatedAt = .now
        } else {
            let payment = Payment(
                name: trimmedName,
                amount: amount,
                frequency: frequency,
                paymentDate: paymentDate,
                type: type,
                category: category,
                notes: trimmedNotes,
                isCancelSoon: isCancelSoon,
                trialEndDate: trialEndDate,
                cancelURL: cancelURL,
                hasReminder: hasReminder
            )
            modelContext.insert(payment)
            payment.paidFrom = account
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
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
