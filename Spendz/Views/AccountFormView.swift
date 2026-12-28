import SwiftData
import SwiftUI

/// Changes an account's name, type and balance. Edits stay in the form until Save.
struct AccountFormView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var accounts: [Account]
    @Query private var payments: [Payment]

    private let account: Account
    private let startsAtBalance: Bool

    @State private var name: String
    @State private var kind: AccountKind
    @State private var balanceText = ""
    @State private var isOverdrawn: Bool
    @State private var todayHasLeft = false
    @State private var isRemovingBalance = false
    @State private var saveFailed = false
    @FocusState private var isBalanceFocused: Bool

    init(account: Account, startsAtBalance: Bool = false) {
        self.account = account
        self.startsAtBalance = startsAtBalance
        _name = State(initialValue: account.name)
        _kind = State(initialValue: account.kind)
        _isOverdrawn = State(initialValue: (account.balance ?? 0) < 0)
    }

    private var cleanName: String? {
        AccountName.clean(name, existing: accounts.filter { $0.id != account.id }.map(\.name))
    }

    private var balance: Decimal? {
        AmountParser.parse(balanceText, allowsZero: true).map { isOverdrawn ? -$0 : $0 }
    }

    private var hasPaymentsToday: Bool {
        payments.leaving(account, among: accounts).hasAnyDue(on: .now)
    }

    var body: some View {
        NavigationStack {
            Form {
                if startsAtBalance {
                    balanceSection
                    detailsSection
                } else {
                    detailsSection
                    balanceSection
                }
            }
            .monospacedDigit()
            .screenBackground()
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.accountForm)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(cleanName == nil || (kind != .card && !balanceText.isEmpty && balance == nil))
                }
            }
            .onAppear { isBalanceFocused = startsAtBalance }
            .failureAlert("Couldn't save the account", isPresented: $saveFailed)
        }
    }

    private var detailsSection: some View {
        Section {
            LabeledField("Name", text: $name)
                .textInputAutocapitalization(.words)
            Picker("Type", selection: $kind) {
                ForEach(AccountKind.allCases) { Text($0.title) }
            }
        } footer: {
            if kind == .card {
                Text("A credit card has no balance in Spendz, because it is money you owe.")
            }
        }
    }

    @ViewBuilder
    private var balanceSection: some View {
        if kind != .card {
            Section {
                AmountField("Balance today", text: $balanceText)
                    .focused($isBalanceFocused)
                Toggle("I'm overdrawn", isOn: $isOverdrawn)
                if hasPaymentsToday {
                    Toggle("Today's payments have left", isOn: $todayHasLeft)
                }
                if let saved = account.balance, let updatedOn = account.balanceUpdatedOn, !isRemovingBalance {
                    LabeledContent("Last balance") {
                        Text("\(saved, format: .money(in: currency)) on \(updatedOn, format: .dateTime.day().month())")
                    }
                    Button("Remove balance", role: .destructive) {
                        balanceText = ""
                        isRemovingBalance = true
                    }
                }
            } footer: {
                if isRemovingBalance {
                    Text("The balance is removed when you save.")
                } else {
                    Text("You don't have to add one. Spendz uses it to estimate your balance on later days, and it stays on this phone.")
                }
            }
        }
    }

    private func save() {
        guard let cleanName else { return }
        account.name = cleanName
        if isRemovingBalance { account.removeBalance() }
        if let balance { account.setBalance(balance, isAfterPayments: hasPaymentsToday && todayHasLeft) }
        // Last, as a card can't keep a balance.
        if account.kind != kind { account.kind = kind }
        account.updatedAt = .now
        do {
            try modelContext.saveOrRollback()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

#Preview {
    AccountFormView(account: Account(name: "Barclays"))
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
