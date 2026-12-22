import SwiftData
import SwiftUI

/// The dashboard: what's left, what can be saved, what it all costs, what's due next and where the money goes.
struct HomeView: View {
    let today: Date
    @Binding var selectedTab: AppTab

    @Query(sort: \Payment.name) private var payments: [Payment]
    @Query(sort: \Income.updatedAt, order: .reverse) private var incomes: [Income]
    @Query private var profiles: [Profile]
    @Query private var goals: [SavingsGoal]
    @State private var isEditingIncome = false
    @State private var isShowingSettings = false

    var body: some View {
        let totals = PaymentTotals(payments: payments, on: today)
        let flagged = FlaggedPayments(payments: payments, on: today)

        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    BalanceCard(
                        income: incomes.first,
                        totals: totals,
                        payments: payments,
                        today: today,
                        onEdit: { isEditingIncome = true }
                    )
                    if let ableToSave = AbleToSave(
                        income: incomes.first, payments: payments, goals: goals, from: today
                    ) {
                        AbleToSaveCard(
                            ableToSave: ableToSave,
                            everydaySpending: incomes.first?.everydaySpending,
                            onEdit: { isEditingIncome = true }
                        )
                    }
                    SavingsCard(goals: goals, today: today)
                    if payments.isEmpty {
                        ContentUnavailableView {
                            Label("No payments yet", systemImage: "calendar.badge.plus")
                        } description: {
                            Text("Tap + to add your subscriptions, direct debits, standing orders and bills.")
                        }
                    } else {
                        TotalsRow(totals: totals)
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
            .background(Color(.systemGroupedBackground))
            .navigationTitle(profiles.first.map { "Welcome, \($0.name)" } ?? "Home")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape.fill") { isShowingSettings = true }
                }
                ToolbarItem(placement: .primaryAction) { AddPaymentButton() }
            }
            .paymentDestinations(today: today)
            .sheet(isPresented: $isShowingSettings) {
                SettingsView(name: profiles.first?.name ?? "")
                    .fontDesign(.rounded)
            }
            .sheet(isPresented: $isEditingIncome) {
                IncomeFormView(income: incomes.first)
                    .fontDesign(.rounded)
            }
        }
    }

    private var nextUp: some View {
        let items = UpcomingPayments(payments: payments, in: .month, from: today).items.prefix(3)
        return DashboardSection("Next up this month", seeAll: { selectedTab = .upcoming }) {
            if items.isEmpty {
                Label("Nothing left to pay", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            ForEach(items) { item in
                NavigationLink(value: item.payment.id) {
                    PaymentRow(
                        payment: item.payment,
                        today: today,
                        subtitle: Text(DueDay.title(for: item.date, today: today))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var topCategories: some View {
        let items = CategoryBreakdown(payments: payments, on: today).items
        return DashboardSection("Where it goes", seeAll: { selectedTab = .insights }) {
            ForEach(items.prefix(3)) { item in
                NavigationLink(value: item.category) {
                    CategoryRow(item: item, highestCost: items.first?.monthlyCost ?? 0)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
