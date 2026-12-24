import SwiftData
import SwiftUI

/// The payments found in a statement or a screenshot. The user ticks the ones to add and can correct each first.
struct FoundPaymentsView: View {
    let onFinish: () -> Void
    private let isFromScreenshot: Bool

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Account.name) private var accounts: [Account]
    @State private var found: [FoundPayment]
    @State private var account: Account?
    /// The payment open for correcting.
    @State private var correctedID: FoundPayment.ID?
    @State private var saveFailed = false

    init(statement: Statement, existing: [Payment], onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
        let recurring = RecurringPayments(transactions: statement.transactions, existing: existing)
        _found = State(initialValue: recurring.items)
        isFromScreenshot = false
    }

    init(screenshot: ScreenshotPayments, onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
        _found = State(initialValue: screenshot.items)
        isFromScreenshot = true
    }

    var body: some View {
        let selected = found.filter(\.isSelected)
        let isMissingFrequency = selected.contains { $0.frequency == nil }

        List {
            if !found.isEmpty {
                Section {
                    ForEach($found) { $payment in
                        FoundPaymentRow(payment: $payment) { correctedID = payment.id }
                    }
                } footer: {
                    if isFromScreenshot {
                        Text("Check these against your screenshot, and tap one to correct it. Fill in what's missing in orange, or untick the payment, before you add them.")
                    } else {
                        Text("Tap a payment to correct it. Ones seen only twice, or with very different amounts, start unticked. A yearly bill only shows up in a statement longer than a year.")
                    }
                }
                if isMissingFrequency {
                    Section {
                        Menu("Set missing frequencies") {
                            ForEach(PaymentFrequency.allCases) { frequency in
                                Button { setMissing(frequency) } label: { Text(frequency.title) }
                            }
                        }
                    } footer: {
                        Text("Sets every ticked payment that has no frequency.")
                    }
                }
                if !accounts.isEmpty {
                    Section {
                        Picker("Paid from", selection: $account) {
                            Text("Not set").tag(nil as Account?)
                            ForEach(accounts) { Text($0.name).tag($0 as Account?) }
                        }
                    }
                }
            }
        }
        .screenBackground()
        .overlay {
            if found.isEmpty {
                ContentUnavailableView {
                    Label("No repeating payments found", systemImage: "magnifyingglass")
                } description: {
                    Text("Spendz has to see a payment more than once to know it repeats. If your statements cover one month each, go back and choose three or more at once. You can also add payments yourself.")
                }
            }
        }
        .navigationTitle("Payments found")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.foundPayments)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add \(selected.count)") { add(selected) }
                    .disabled(selected.isEmpty || !selected.allSatisfy(\.isComplete))
            }
        }
        .navigationDestination(item: $correctedID) { id in
            if let index = found.firstIndex(where: { $0.id == id }) {
                FoundPaymentFormView(payment: $found[index])
            }
        }
        .alert("Couldn't add the payments", isPresented: $saveFailed) {
        } message: {
            Text("Nothing was added. Please try again.")
        }
    }

    private func setMissing(_ frequency: PaymentFrequency) {
        for index in found.indices where found[index].isSelected && found[index].frequency == nil {
            found[index].frequency = frequency
        }
    }

    private func add(_ selected: [FoundPayment]) {
        for payment in selected.compactMap({ $0.makePayment() }) {
            modelContext.insert(payment)
            payment.paidFrom = account
        }
        do {
            try modelContext.save()
            onFinish()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
