import SwiftData
import SwiftUI

/// Whether every account covers its payments until payday, and what is safe to spend.
struct WhereYouStandView: View {
    @Environment(\.currency) private var currency
    let today: Date
    let onDone: () -> Void

    @Query(sort: \Account.name) private var accounts: [Account]
    @Query private var incomes: [Income]
    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]

    var body: some View {
        let balances = AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments,
            everydaySpending: profiles.first?.everydaySpending, spendingFrom: profiles.first?.everydaySpendingFrom,
            on: today
        )
        let shortfalls = balances.shortfalls(until: incomes.mainPay, from: today)
        let safe = SafeToSpend(balances: balances, incomes: incomes, payments: payments, from: today)

        ScrollView {
            VStack(spacing: 20) {
                ForEach(shortfalls) { shortfall in
                    HStack(spacing: 12) {
                        IconTile(systemImage: "exclamationmark.triangle.fill", color: .orange)
                        ShortfallText(shortfall: shortfall, today: today)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .explained(by: .shortfall(shortfall, currency: currency))
                    }
                    .card(padding: 14)
                }
                if let safe {
                    if shortfalls.isEmpty && safe.amount >= 0 {
                        StatusLabel(.good, "You're covered until payday")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .card()
                    }
                    SafeToSpendCard(safe: safe)
                } else if shortfalls.isEmpty {
                    ContentUnavailableView {
                        Label("Not enough to go on", systemImage: "calendar.badge.plus")
                    } description: {
                        Text(balances.total == nil
                            ? "Add a balance for a current account to see where you stand."
                            : "Add the payday of your main pay on Home to see if you're covered until then.")
                    }
                }
            }
            .padding()
        }
        .monospacedDigit()
        .background(.canvas)
        .navigationTitle("Where you stand")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.whereYouStand)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: onDone)
            }
        }
    }
}

#Preview {
    NavigationStack { WhereYouStandView(today: .now) {} }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
