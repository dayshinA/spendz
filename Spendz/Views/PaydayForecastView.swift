import SwiftData
import SwiftUI

/// Whether today's balance lasts until payday. Starts from the saved balances, or from one typed here, which is never saved.
struct PaydayForecastView: View {
    @Environment(\.currency) private var currency
    let today: Date

    @Query(sort: \Account.name) private var accounts: [Account]
    @Query private var incomes: [Income]
    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var isTypingBalance = false
    @State private var balanceText = ""
    @State private var isOverdrawn = false
    @State private var todayHasLeft = false

    var body: some View {
        let mainPay = incomes.mainPay
        let balances = AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments,
            everydaySpending: profiles.first?.everydaySpending, spendingFrom: profiles.first?.everydaySpendingFrom,
            on: today
        )

        Form {
            if let mainPay, PayPeriod(income: mainPay, on: today) != nil {
                if let total = balances.total, !isTypingBalance {
                    savedBalances(balances, total: total)
                    if let forecast = PaydayForecast(
                        balances: balances, incomes: incomes, payments: payments,
                        everydaySpending: profiles.first?.everydaySpending, from: today
                    ) {
                        results(forecast)
                    }
                } else {
                    typedBalance(hasSaved: balances.total != nil)
                }
                if isTypingBalance || balances.total == nil, let balance = AmountParser.parse(balanceText, allowsZero: true), let forecast = PaydayForecast(
                    balance: isOverdrawn ? -balance : balance, incomes: incomes, payments: payments,
                    everydaySpending: profiles.first?.everydaySpending, todayHasLeft: todayHasLeft, from: today
                ) {
                    results(forecast)
                }
            } else {
                ContentUnavailableView {
                    Label("When's payday?", systemImage: "calendar.badge.plus")
                } description: {
                    Text(mainPay == nil
                        ? "Add a regular income on Home, or choose which one is your main pay, then come back."
                        : "Add the payday of your main pay on Home, then come back.")
                }
                .listRowBackground(Color.clear)
            }
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Until payday")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.paydayForecast)
    }

    private func savedBalances(_ balances: AccountBalances, total: Decimal) -> some View {
        Section {
            ForEach(balances.counted, id: \.account.id) { estimate in
                LabeledContent(estimate.account.name, value: estimate.amount, format: .money(in: currency))
            }
            LabeledContent {
                Text(total, format: .money(in: currency))
                    .foregroundStyle(.primary)
            } label: {
                Text("Balance today")
                BalanceStatus(daysSinceUpdate: balances.daysSinceUpdate)
            }
            .bold()
            .accessibilityElement(children: .combine)
            NavigationLink("Update balances") { AccountBalancesView(today: today) }
            Button("Use another balance") { isTypingBalance = true }
        } footer: {
            let missing = balances.items.filter { $0.account.kind == .current && $0.estimate == nil }.map(\.account.name)
            if !missing.isEmpty {
                Text("Not counted, because they have no balance: \(missing.formatted(.list(type: .and))).")
            }
        }
    }

    private func typedBalance(hasSaved: Bool) -> some View {
        Section {
            AmountField("Balance today", text: $balanceText)
            Toggle("I'm overdrawn", isOn: $isOverdrawn)
            if payments.hasAnyDue(on: today) {
                Toggle("Today's payments have left", isOn: $todayHasLeft)
            }
            if hasSaved {
                Button("Use my saved balances") { isTypingBalance = false }
            }
        } footer: {
            if hasSaved {
                Text("Add up all the accounts you pay from. This one isn't saved.")
            } else {
                Text("Add up all the accounts you pay from. It isn't saved. To start from here next time, add your account balances on Home.")
            }
        }
    }

    @ViewBuilder
    private func results(_ forecast: PaydayForecast) -> some View {
        let lowestDay = DueDay.title(for: forecast.lowest.date, today: today)

        Section {
            HeadlineFigure(
                title: "Lowest point",
                amount: forecast.lowest.balance,
                detail: Text("\(lowestDay), with payday on \(forecast.nextPayday, format: .dateTime.weekday().day().month())")
            )
            .explained(by: .lowestPoint(forecast, currency: currency))
            if let short = forecast.firstShort {
                let start = DueDay.title(for: short.date, today: today)
                StatusLabel(
                    .warning, "You'd be up to \(forecast.shortfall, format: .money(in: currency)) short, starting \(start)."
                )
            } else {
                StatusLabel(.good, "You'd make it to payday")
            }
            PaydayForecastChart(forecast: forecast)
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if profiles.first?.everydaySpending == nil {
                    Text("You haven't set your everyday spending, so only payments are taken off. You can add it on Home.")
                } else {
                    Text("Your everyday spending is spread evenly over the days until payday.")
                }
                if incomes.contains(where: { $0.isRegular && PayPeriod(income: $0, on: today) == nil }) {
                    Text("A regular income with no payday isn't counted.")
                }
            }
        }
        let busyDays = forecast.days.filter { !$0.payments.isEmpty || $0.moneyIn > 0 }
        if !busyDays.isEmpty {
            Section("Payments and money in") {
                ForEach(busyDays) { PaydayForecastRow(day: $0, today: today) }
            }
        }
    }
}

#Preview {
    NavigationStack { PaydayForecastView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
