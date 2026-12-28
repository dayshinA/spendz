import SwiftData
import SwiftUI

/// The dashboard: what's left on a purple top, what's safe to spend, what can be saved, what's due next and the tools.
struct HomeView: View {
    let today: Date
    @Binding var selectedTab: AppTab

    @Environment(\.self) private var environment
    @Environment(\.modelContext) private var modelContext
    @Environment(GuidedTour.self) private var tour: GuidedTour?
    @Query(sort: \Payment.name) private var payments: [Payment]
    @Query private var incomes: [Income]
    @Query private var profiles: [Profile]
    @Query private var goals: [SavingsGoal]
    @Query(sort: \Account.name) private var accounts: [Account]
    @State private var isAddingPayment = false
    @State private var isShowingIncomes = false
    @State private var isAddingIncome = false
    @State private var openIncome: Income?
    @State private var openOffer: SavingsOffer?
    @State private var offerFailed = false
    @State private var isShowingSettings = false
    @State private var isCheckingStatement = false

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let income = IncomeTotals(incomes: incomes, on: today)
        let offer = SavingsOffer(incomes: incomes, goals: goals, on: today)
        let flagged = FlaggedPayments(payments: payments, on: today)

        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 20) {
                        HomeHeader(
                            income: income,
                            incomes: incomes,
                            totals: totals,
                            payments: payments,
                            today: today,
                            onAdd: { isAddingIncome = true },
                            onEdit: { isShowingIncomes = true },
                            onAddPayday: { openIncome = $0 }
                        )
                        .padding(.bottom, 10)
                        .background { HomeHeaderBackground() }
                        VStack(spacing: 20) {
                            untilPayday
                            if let offer {
                                SavingsOfferCard(
                                    income: offer.income,
                                    onAccept: { openOffer = offer },
                                    onDecline: { decline(offer) }
                                )
                            }
                            if !flagged.payments.isEmpty {
                                FlaggedCard(flagged: flagged, today: today)
                            }
                            SavingsCard(
                                ableToSave: AbleToSave(
                                    monthlyIncome: income.monthly, everydaySpending: profiles.first?.everydaySpending,
                                    payments: payments, goals: goals, from: today
                                ),
                                goals: goals,
                                today: today
                            )
                            .tourTarget(.savings)
                            if payments.isEmpty {
                                ContentUnavailableView {
                                    Label("No payments yet", systemImage: "calendar.badge.plus")
                                } description: {
                                    Text("Tap + to add your subscriptions, direct debits, standing orders and bills.")
                                }
                            } else {
                                nextUp
                            }
                            tools
                        }
                        .padding([.horizontal, .bottom])
                    }
                }
                // Brings each step's target on screen, as the savings card can be below the fold.
                .onChange(of: tour?.step) { _, step in
                    let isLowDown = step == .savings || step == .tools
                    // Back at the top for the other steps, and once the tour is over.
                    withAnimation { scroll.scrollTo(isLowDown ? step : .whatsLeft, anchor: isLowDown ? .bottom : .top) }
                }
            }
            .background(.canvas)
            .shrinksTabBar()
            .navigationTitle(profiles.first.map { "Welcome, \($0.name)" } ?? "Home")
            .navigationBarTitleDisplayMode(.inline)
            // Resolved here, as the bar's dark scheme would pick the dark mode purple and leave a seam.
            .toolbarBackground(Color.balanceTop.resolve(in: environment), for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape.fill") { isShowingSettings = true }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add payment", systemImage: "plus") { isAddingPayment = true }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.circle)
                        .tint(.white)
                        .foregroundStyle(.balanceBottom)
                }
            }
            .paymentDestinations(today: today)
            .navigationDestination(isPresented: $isShowingIncomes) { IncomesView() }
            // Not on the button, as the form would take on the purple bar's white text.
            .sheet(isPresented: $isAddingPayment) {
                PaymentFormView()
                    .fontDesign(.rounded)
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView(name: profiles.first?.name ?? "")
                    .fontDesign(.rounded)
            }
            .sheet(isPresented: $isCheckingStatement) {
                NavigationStack {
                    ImportStatementView(purpose: .checkUp) { isCheckingStatement = false }
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Cancel") { isCheckingStatement = false }
                            }
                        }
                }
                .fontDesign(.rounded)
            }
            // Kept apart from the offer on the card, which is gone as soon as it is answered.
            .sheet(item: $openOffer) {
                SavingsOfferFormView(offer: $0)
                    .fontDesign(.rounded)
            }
            .failureAlert("Couldn't save your answer", isPresented: $offerFailed)
            .sheet(isPresented: $isAddingIncome) {
                IncomeFormView(income: nil)
                    .fontDesign(.rounded)
            }
            .sheet(item: $openIncome) {
                IncomeFormView(income: $0)
                    .fontDesign(.rounded)
            }
        }
    }

    private func decline(_ offer: SavingsOffer) {
        offer.decline()
        do {
            try modelContext.saveOrRollback()
        } catch {
            offerFailed = true
        }
    }

    /// Nothing until a current account has a balance and the main pay a payday.
    @ViewBuilder
    private var untilPayday: some View {
        let balances = AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments,
            everydaySpending: profiles.first?.everydaySpending, spendingFrom: profiles.first?.everydaySpendingFrom,
            on: today
        )
        let shortfalls = balances.shortfalls(until: incomes.mainPay, from: today)
        if !shortfalls.isEmpty {
            ShortfallCard(
                shortfalls: shortfalls,
                daysSinceUpdate: balances.items.compactMap { $0.estimate?.daysSinceUpdate }.max() ?? 0,
                today: today
            )
        }
        if let safe = SafeToSpend(balances: balances, incomes: incomes, payments: payments, from: today) {
            SafeToSpendCard(safe: safe)
        }
    }

    private var tools: some View {
        DashboardSection("Tools") {
            VStack(spacing: 0) {
                NavigationLink {
                    PaydayForecastView(today: today)
                } label: {
                    ToolRow(
                        title: "Will I make it to payday?", subtitle: "Check today's balance",
                        systemImage: "chart.line.downtrend.xyaxis"
                    )
                }
                Divider()
                NavigationLink {
                    AccountBalancesView(today: today)
                } label: {
                    ToolRow(
                        title: "Account balances", subtitle: "What's in each account today",
                        systemImage: "building.columns.fill"
                    )
                }
                Divider()
                NavigationLink {
                    CalculatorView(today: today)
                } label: {
                    ToolRow(title: "Calculator", subtitle: "Can I afford this?", systemImage: "plus.forwardslash.minus")
                }
                if !payments.isEmpty {
                    Divider()
                    Button { isCheckingStatement = true } label: {
                        ToolRow(
                            title: "Statement check-up", subtitle: "Has a price changed?",
                            systemImage: "doc.text.magnifyingglass"
                        )
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.vertical, 4)
            .card(padding: 0)
            .tourTarget(.tools)
        }
    }

    private var nextUp: some View {
        let items = UpcomingPayments(payments: payments, in: .month, from: today).items.prefix(3)
        return DashboardSection("Next up", seeAll: { selectedTab = .upcoming }) {
            if items.isEmpty {
                Label("Nothing left to pay this month", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
            } else {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        if item.id != items.first?.id { Divider() }
                        NavigationLink(value: item.payment.id) {
                            NextUpRow(item: item, today: today)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 4)
                .card(padding: 0)
            }
        }
    }
}
