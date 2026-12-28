import SwiftData
import SwiftUI

/// The user's accounts, with ways to add, change and delete them. Changes are saved at once.
struct AccountsSection: View {
    let country: Country

    @Environment(\.currency) private var currency
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Account.name) private var accounts: [Account]
    @Query private var incomes: [Income]
    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var isNaming = false
    @State private var openAccount: Account?
    @State private var changeFailed = false

    var body: some View {
        let suggestions = AccountName.suggestions(for: country, existing: accounts.map(\.name))

        let estimates = Dictionary(uniqueKeysWithValues: AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments,
            everydaySpending: profiles.first?.everydaySpending, spendingFrom: profiles.first?.everydaySpendingFrom,
            on: .now
        ).items.map { ($0.id, $0.estimate) })

        Section {
            ForEach(accounts) { account in
                Button { openAccount = account } label: {
                    row(account, estimate: estimates[account.id] ?? nil)
                }
                .foregroundStyle(.primary)
            }
            .onDelete { offsets in delete(offsets.map { accounts[$0] }) }
            Button("Add account", systemImage: "plus") { isNaming = true }
                .accountNameAlert(isPresented: $isNaming)
        } header: {
            Text("Accounts and cards")
        } footer: {
            if !accounts.isEmpty {
                Text("Tap an account to change its name, type or balance, or swipe left to delete it. Its payments stay in the app.")
            }
        }
        .sheet(item: $openAccount) {
            AccountFormView(account: $0)
                .fontDesign(.rounded)
        }
        .failureAlert("Couldn't save the change", isPresented: $changeFailed)

        if !suggestions.isEmpty {
            Section("Quick add") {
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(suggestions, id: \.self) { name in
                            Button(name) { add(name) }
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.capsule)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .listRowInsets(.init())
                .listRowBackground(Color.clear)
            }
        }
    }

    private func row(_ account: Account, estimate: BalanceEstimate?) -> some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(account.name)
                    if let estimate {
                        BalanceStatus(daysSinceUpdate: estimate.daysSinceUpdate)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } icon: {
                Image(systemName: account.kind.systemImage)
            }
            Spacer()
            if let estimate {
                Text(estimate.amount, format: .money(in: currency))
                    .foregroundStyle(estimate.amount < 0 ? .red : .secondary)
            } else if account.kind != .card {
                Text("Add balance")
                    .foregroundStyle(.tint)
            }
        }
        .monospacedDigit()
        .contentShape(.rect)
    }

    private func add(_ name: String) {
        modelContext.insert(Account(name: name, kind: AccountName.kind(ofSuggested: name)))
        do {
            try modelContext.saveOrRollback()
        } catch {
            changeFailed = true
        }
    }

    private func delete(_ accounts: [Account]) {
        do {
            try modelContext.deleteAndSave(accounts)
        } catch {
            changeFailed = true
        }
    }
}
