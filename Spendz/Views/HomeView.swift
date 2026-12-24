import SwiftData
import SwiftUI

/// The dashboard: what's left, what can be saved, what it all costs, what's due next and where the money goes.
struct HomeView: View {
    let today: Date
    @Binding var selectedTab: AppTab

    @Environment(\.modelContext) private var modelContext
    @Environment(GuidedTour.self) private var tour: GuidedTour?
    @Query(sort: \Payment.name) private var payments: [Payment]
    @Query private var incomes: [Income]
    @Query private var profiles: [Profile]
    @Query private var goals: [SavingsGoal]
    @State private var isShowingIncomes = false
    @State private var isAddingIncome = false
    @State private var openIncome: Income?
    @State private var isEditingSpending = false
    @State private var openOffer: SavingsOffer?
    @State private var offerFailed = false
    @State private var isShowingSettings = false
    @State private var isCheckingStatement = false

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let income = IncomeTotals(incomes: incomes, on: today)
        let everydaySpending = profiles.first?.everydaySpending
        let offer = SavingsOffer(incomes: incomes, goals: goals, on: today)
        let flagged = FlaggedPayments(payments: payments, on: today)

        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 20) {
                        BalanceCard(
                            income: income,
                            mainPay: incomes.mainPay,
                            totals: totals,
                            payments: payments,
                            hasOneOffIncome: incomes.contains { !$0.isRegular },
                            today: today,
                            onAdd: { isAddingIncome = true },
                            onEdit: { isShowingIncomes = true },
                            onAddPayday: { openIncome = $0 }
                        )
                        .tourTarget(.whatsLeft)
                        if let offer {
                            SavingsOfferCard(
                                income: offer.income,
                                onAccept: { openOffer = offer },
                                onDecline: { decline(offer) }
                            )
                        }
                        if !payments.isEmpty {
                            TotalsRow(totals: totals)
                        }
                        if let ableToSave = AbleToSave(
                            monthlyIncome: income.monthly, everydaySpending: everydaySpending,
                            payments: payments, goals: goals, from: today
                        ) {
                            AbleToSaveCard(
                                ableToSave: ableToSave,
                                everydaySpending: everydaySpending,
                                onEdit: { isEditingSpending = true }
                            )
                        }
                        SavingsCard(goals: goals, today: today)
                            .tourTarget(.savings)
                        LinkCard(
                            title: "Will I make it to payday?", subtitle: "Check today's balance",
                            systemImage: "chart.line.downtrend.xyaxis", color: .blue
                        ) {
                            PaydayForecastView(today: today)
                        }
                        LinkCard(
                            title: "Calculator", subtitle: "Can I afford this?",
                            systemImage: "plus.forwardslash.minus", color: .orange
                        ) {
                            CalculatorView(today: today)
                        }
                        if !payments.isEmpty {
                            Button { isCheckingStatement = true } label: {
                                LinkCardLabel(
                                    title: "Statement check-up", subtitle: "Has a price changed?",
                                    systemImage: "doc.text.magnifyingglass", color: .teal
                                )
                            }
                            .buttonStyle(.card)
                        }
                        if payments.isEmpty {
                            ContentUnavailableView {
                                Label("No payments yet", systemImage: "calendar.badge.plus")
                            } description: {
                                Text("Tap + to add your subscriptions, direct debits, standing orders and bills.")
                            }
                        } else {
                            if !flagged.payments.isEmpty {
                                FlaggedCard(flagged: flagged, today: today)
                            }
                            nextUp
                            if totals.count > 0 {
                                topCategories
                            }
                        }
                    }
                    .padding()
                }
                // Brings each step's target on screen, as the savings card can be below the fold.
                .onChange(of: tour?.step) { _, step in
                    guard let step, step.pointsAtCard else { return }
                    withAnimation { scroll.scrollTo(step, anchor: step == .savings ? .bottom : .top) }
                }
            }
            .background(.canvas)
            .shrinksTabBar()
            .navigationTitle(profiles.first.map { "Welcome, \($0.name)" } ?? "Home")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape.fill") { isShowingSettings = true }
                }
                ToolbarItem(placement: .primaryAction) { AddPaymentButton() }
            }
            .paymentDestinations(today: today)
            .navigationDestination(isPresented: $isShowingIncomes) { IncomesView() }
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
            .alert("Couldn't save your answer", isPresented: $offerFailed) {
            } message: {
                Text("Please try again.")
            }
            .sheet(isPresented: $isAddingIncome) {
                IncomeFormView(income: nil)
                    .fontDesign(.rounded)
            }
            .sheet(item: $openIncome) {
                IncomeFormView(income: $0)
                    .fontDesign(.rounded)
            }
            .sheet(isPresented: $isEditingSpending) {
                EverydaySpendingFormView(spending: everydaySpending)
                    .fontDesign(.rounded)
            }
        }
    }

    private func decline(_ offer: SavingsOffer) {
        offer.decline()
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            offerFailed = true
        }
    }

    private var nextUp: some View {
        let items = UpcomingPayments(payments: payments, in: .month, from: today).items.prefix(6)
        return DashboardSection("Next up this month", seeAll: { selectedTab = .upcoming }) {
            if items.isEmpty {
                Label("Nothing left to pay", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: item.payment.id) {
                                NextUpCard(item: item, today: today)
                            }
                            .buttonStyle(.card)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                // Lets the cards and their shadows reach the edges of the screen.
                .scrollClipDisabled()
            }
        }
    }

    private var topCategories: some View {
        let items = CategoryBreakdown(payments: payments, on: today).items
        return DashboardSection("Where it goes", seeAll: { selectedTab = .insights }) {
            VStack(spacing: 18) {
                ForEach(items.prefix(3)) { item in
                    NavigationLink(value: item.category) {
                        CategoryRow(item: item, highestCost: items.first?.monthlyCost ?? 0)
                    }
                    .buttonStyle(.plain)
                }
            }
            .card()
        }
    }
}
