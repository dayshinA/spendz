import SwiftData
import SwiftUI

/// The repeating payments found in a statement. The user ticks the ones to add and can correct each first.
struct FoundPaymentsView: View {
    let onFinish: () -> Void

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
    }

    var body: some View {
        let selected = found.filter(\.isSelected)

        List {
            if !found.isEmpty {
                Section {
                    ForEach($found) { $payment in
                        FoundPaymentRow(payment: $payment) { correctedID = payment.id }
                    }
                } footer: {
                    Text("Tap a payment to correct it. Ones seen only twice, or with very different amounts, start unticked. A yearly bill only shows up in a statement longer than a year.")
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
                    Text("Try a statement that covers three months or more, or add your payments yourself.")
                }
            }
        }
        .navigationTitle("Payments found")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add \(selected.count)") { add(selected) }
                    .disabled(selected.isEmpty)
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

    private func add(_ selected: [FoundPayment]) {
        for found in selected {
            let payment = found.makePayment()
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
