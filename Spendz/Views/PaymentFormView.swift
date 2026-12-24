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
    /// Nil when the payment isn't shared.
    @State private var shareText: String?
    @State private var frequency: PaymentFrequency
    @State private var paymentDate: Date
    @State private var type: PaymentType
    @State private var category: PaymentCategory
    @State private var account: Account?
    @State private var isAddingAccount = false
    @State private var notes: String
    /// Nil when no name has been matched on a statement.
    @State private var bankName: String?
    @State private var isCancelSoon: Bool
    @State private var trialEndDate: Date?
    @State private var endDate: Date?
    @State private var cancelLinkText: String
    @State private var hasReminder: Bool
    @State private var saveFailed = false

    init(payment: Payment? = nil) {
        self.payment = payment
        _name = State(initialValue: payment?.name ?? "")
        _amountText = State(initialValue: payment.map { AmountParser.text(for: $0.amount) } ?? "")
        _shareText = State(initialValue: payment?.ownShare.map { AmountParser.text(for: $0) })
        _frequency = State(initialValue: payment?.frequency ?? .monthly)
        _paymentDate = State(initialValue: payment?.paymentDate ?? .now)
        _type = State(initialValue: payment?.type ?? .subscription)
        _category = State(initialValue: payment?.category ?? .other)
        _account = State(initialValue: payment?.paidFrom)
        _notes = State(initialValue: payment?.notes ?? "")
        _bankName = State(initialValue: payment?.bankName)
        _isCancelSoon = State(initialValue: payment?.isCancelSoon ?? false)
        _trialEndDate = State(initialValue: payment?.trialEndDate)
        _endDate = State(initialValue: payment?.endDate)
        _cancelLinkText = State(initialValue: payment?.cancelURL?.absoluteString ?? "")
        _hasReminder = State(initialValue: payment?.hasReminder ?? false)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var amount: Decimal? {
        AmountParser.parse(amountText)
    }

    /// Nil when it isn't shared, or when the typed share isn't less than the amount.
    private var ownShare: Decimal? {
        guard let amount, let shareText, let share = AmountParser.parse(shareText), share < amount else { return nil }
        return share
    }

    private var isShareInvalid: Bool { shareText != nil && ownShare == nil }

    private var isShared: Binding<Bool> {
        // Most shared bills are split in two, so half is the likeliest share.
        Binding { shareText != nil } set: {
            let half = amount.map { AmountParser.text(for: ($0 / 2).rounded(scale: 2, .plain)) }
            shareText = $0 ? half ?? "" : nil
        }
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

    private var hasEndDate: Binding<Bool> {
        Binding { endDate != nil } set: {
            // A year is a common contract length. Counts from today, so an old payment doesn't end at once.
            let start = max(paymentDate, .now)
            endDate = $0 ? Calendar.current.date(byAdding: .year, value: 1, to: start) ?? start : nil
            if $0 { hasReminder = true }
        }
    }

    private var isEndDateInvalid: Bool {
        guard let endDate else { return false }
        return Calendar.current.startOfDay(for: endDate) < Calendar.current.startOfDay(for: paymentDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                if payment == nil {
                    Section {
                        NavigationLink {
                            CommonPaymentsView(onPick: fill)
                        } label: {
                            Label("Choose a common payment", systemImage: "text.badge.plus")
                        }
                        NavigationLink {
                            ImportStatementView(purpose: .findPayments) { dismiss() }
                        } label: {
                            Label("Import a bank statement", systemImage: "doc.text.magnifyingglass")
                        }
                        NavigationLink {
                            ImportScreenshotView { dismiss() }
                        } label: {
                            Label("Import from a screenshot", systemImage: "text.viewfinder")
                        }
                    } footer: {
                        Text("Or fill in the details yourself.")
                    }
                }
                Section {
                    labeledField("Name", text: $name)
                    labeledField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("Frequency", selection: $frequency) {
                        ForEach(PaymentFrequency.allCases) { Text($0.title) }
                    }
                    DatePicker("Payment date", selection: $paymentDate, displayedComponents: .date)
                }
                sharedSection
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
                if let bankName {
                    Section {
                        labeledField("Name on statements", text: Binding { bankName } set: { self.bankName = $0 })
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                    } footer: {
                        Text("How your bank writes this company. Clear it if it's wrong.")
                    }
                }
                Section {
                    TextField("Notes", text: $notes, axis: .vertical)
                }
                endDateSection
                flagsSection
                ReminderSection(isOn: $hasReminder)
            }
            .screenBackground()
            .navigationTitle(payment == nil ? "New payment" : "Edit payment")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.paymentForm)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(
                            trimmedName.isEmpty || amount == nil || isShareInvalid
                                || isCancelLinkInvalid || isEndDateInvalid
                        )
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

    private var sharedSection: some View {
        Section {
            Toggle("Shared with someone", isOn: isShared)
            if let shareText {
                labeledField("Your share", text: Binding { shareText } set: { self.shareText = $0 })
                    .keyboardType(.decimalPad)
            }
        } footer: {
            if isShareInvalid, amount != nil, shareText?.isEmpty == false {
                Text("Enter a share that is less than the amount.")
                    .foregroundStyle(.red)
            } else if shareText != nil {
                Text("The amount above is the full price. Spendz only counts your share in your totals.")
            }
        }
    }

    private var endDateSection: some View {
        Section {
            Toggle("Has an end date", isOn: hasEndDate)
            if let endDate {
                DatePicker(
                    "Ends on",
                    selection: Binding { endDate } set: { self.endDate = $0 },
                    displayedComponents: .date
                )
            }
        } footer: {
            if isEndDateInvalid {
                Text("Choose an end date on or after the payment date.")
                    .foregroundStyle(.red)
            } else {
                Text("For a contract or finance plan. Spendz stops counting the payment after this day.")
            }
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
            labeledField("Cancel page link", text: $cancelLinkText)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if isFlagged, let amount {
                let saving = PaymentTotals(amount: ownShare ?? amount, frequency: frequency)
                LabeledContent("Monthly saving", value: saving.monthlyCost, format: .money(in: currency))
                    .explained(by: .cost(
                        name: trimmedName.isEmpty ? String(localized: "This payment") : trimmedName,
                        amount: ownShare ?? amount, frequency: frequency, currency: currency
                    ))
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

    /// Replaces the link even when the new one is empty, so an earlier pick's link never stays behind.
    private func fill(from common: CommonPayment) {
        name = common.name
        type = common.type
        category = common.category
        cancelLinkText = common.cancelURL?.absoluteString ?? ""
    }

    private func save() {
        guard let amount else { return }
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let payment {
            payment.name = trimmedName
            payment.changePrice(to: amount, frequency: frequency)
            payment.ownShare = ownShare
            payment.paymentDate = paymentDate
            payment.type = type
            payment.category = category
            payment.paidFrom = account
            payment.notes = trimmedNotes
            let bankKey = PaymentDescription(bankName ?? "").key
            payment.bankName = bankKey.isEmpty ? nil : bankKey
            payment.isCancelSoon = isCancelSoon
            payment.trialEndDate = trialEndDate
            payment.endDate = endDate
            payment.cancelURL = cancelURL
            payment.hasReminder = hasReminder
            payment.updatedAt = .now
        } else {
            let payment = Payment(
                name: trimmedName,
                amount: amount,
                ownShare: ownShare,
                frequency: frequency,
                paymentDate: paymentDate,
                type: type,
                category: category,
                notes: trimmedNotes,
                isCancelSoon: isCancelSoon,
                trialEndDate: trialEndDate,
                endDate: endDate,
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
