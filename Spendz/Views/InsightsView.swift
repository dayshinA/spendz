import SwiftData
import SwiftUI

/// A link to the year ahead, then insights into spending, income or savings, one at a time.
struct InsightsView: View {
    let today: Date

    @Query private var payments: [Payment]
    @Query private var incomes: [Income]
    @Query(sort: \SavingsGoal.name) private var goals: [SavingsGoal]
    @State private var tab = InsightsTab.spending

    var body: some View {
        NavigationStack {
            List {
                if !payments.active(on: today).isEmpty {
                    Section { yearAheadLink }
                        .listSectionSpacing(.compact)
                }
                Section {
                    Picker("Insights", selection: $tab) {
                        ForEach(InsightsTab.allCases) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(.init())
                }
                .listRowBackground(Color.clear)
                .listSectionSpacing(.compact)

                switch tab {
                case .spending: SpendingInsightsSections(payments: payments, today: today)
                case .income: IncomeInsightsSections(incomes: incomes, payments: payments, today: today)
                case .savings: SavingsInsightsSections(goals: goals, payments: payments, today: today)
                }
            }
            .monospacedDigit()
            .headerProminence(.increased)
            .screenBackground()
            .shrinksTabBar()
            .navigationTitle("Insights")
            .screenGuide(.insights)
            .paymentDestinations(today: today)
        }
    }

    private var yearAheadLink: some View {
        NavigationLink {
            YearAheadView(today: today)
        } label: {
            HStack(spacing: 12) {
                IconTile(systemImage: "calendar", color: .balanceTop)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Year ahead")
                        .font(.headline)
                    Text("See tight and expensive months coming")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

#Preview {
    InsightsView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
