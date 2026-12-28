import SwiftData
import SwiftUI

/// The quick update: every account with its estimate, to confirm with a tap or correct.
struct AccountBalancesView: View {
    @Environment(\.currency) private var currency
    @Environment(\.modelContext) private var modelContext
    let today: Date

    @Query(sort: \Account.name) private var accounts: [Account]
    @Query private var incomes: [Income]
    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var openAccount: Account?
    @State private var isAddingAccount = false
    @State private var saveFailed = false

    var body: some View {
        let balances = AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments,
            everydaySpending: profiles.first?.everydaySpending, spendingFrom: profiles.first?.everydaySpendingFrom,
            on: today
        )
        let shortfalls = balances.shortfalls(until: incomes.mainPay, from: today)

        List {
            if let total = balances.total {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        HeadlineFigure(title: "In your current accounts", amount: total)
                        BalanceStatus(daysSinceUpdate: balances.daysSinceUpdate)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
                .listRowBackground(Color.clear)
            }
            section("Current accounts", .current, in: balances, shortfalls)
            section("Savings accounts", .savings, in: balances, shortfalls)
            Section {
                Button("Add account", systemImage: "plus") { isAddingAccount = true }
                    .accountNameAlert(isPresented: $isAddingAccount)
            } footer: {
                VStack(alignment: .leading, spacing: 6) { notes(balances) }
            }
            if let profile = profiles.first, balances.total != nil {
                BalanceNudgeSection(profile: profile)
            }
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Account balances")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.accountBalances)
        .sheet(item: $openAccount) {
            AccountFormView(account: $0, startsAtBalance: true)
                .fontDesign(.rounded)
        }
        .failureAlert("Couldn't save the balance", isPresented: $saveFailed)
    }

    @ViewBuilder
    private func section(
        _ title: LocalizedStringKey, _ kind: AccountKind, in balances: AccountBalances, _ shortfalls: [AccountShortfall]
    ) -> some View {
        let items = balances.items.filter { $0.account.kind == kind }
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { item in
                    BalanceRow(
                        item: item, shortfall: shortfalls.first { $0.id == item.id }, today: today, onConfirm: confirm
                    ) { openAccount = item.account }
                }
            }
        }
    }

    /// What the estimates can't know about.
    @ViewBuilder
    private func notes(_ balances: AccountBalances) -> some View {
        if balances.items.contains(where: { $0.estimate != nil }) {
            if balances.paymentsWithoutAccount > 0 {
                Text("^[\(balances.paymentsWithoutAccount) payment](inflect: true) with no account can't be taken off. Edit a payment to choose its account.")
            }
            if !balances.incomesWithoutAccount.isEmpty {
                Text("Not added, because no account is chosen: \(names(balances.incomesWithoutAccount)). Edit your income on Home to choose one.")
            }
            if !balances.incomesWithoutPayday.isEmpty {
                Text("Not added, because no payday is set: \(names(balances.incomesWithoutPayday)).")
            }
            if balances.isSpendingWithoutAccount {
                Text("Everyday spending isn't taken off until you choose the account it leaves from.")
            }
        }
        if accounts.contains(where: { $0.kind == .card }) {
            Text("Credit cards aren't listed, because their balance is money you owe.")
        }
        Text("Spendz can't see your bank, and your balances stay on this phone.")
    }

    private func names(_ incomes: [Income]) -> String {
        incomes.map(\.name).formatted(.list(type: .and))
    }

    private func confirm(_ estimate: BalanceEstimate) {
        // The estimate already has today's payments taken off.
        estimate.account.setBalance(estimate.amount, isAfterPayments: true)
        estimate.account.updatedAt = .now
        do {
            try modelContext.saveOrRollback()
        } catch {
            saveFailed = true
        }
    }
}

#Preview {
    NavigationStack { AccountBalancesView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
