import SwiftData
import SwiftUI

/// Every income, regular then one-off, with everyday spending below. Rows open in a form.
struct IncomesView: View {
    @Environment(\.currency) private var currency
    @Query(sort: \Income.name) private var incomes: [Income]
    @Query private var profiles: [Profile]
    @State private var openIncome: Income?
    @State private var isAdding = false
    @State private var isEditingSpending = false

    private var oneOff: [Income] {
        incomes.filter { !$0.isRegular }
            .sorted { ($0.receivedOn ?? .distantPast) > ($1.receivedOn ?? .distantPast) }
    }

    var body: some View {
        List {
            section("Regular", incomes.filter(\.isRegular))
            section("One-off", oneOff)
            Section {
                Button { isEditingSpending = true } label: {
                    LabeledContent("Everyday spending") {
                        if let spending = profiles.first?.everydaySpending {
                            Text(spending, format: .money(in: currency))
                        } else {
                            Text("Not set")
                        }
                    }
                    .foregroundStyle(Color.primary)
                }
            } footer: {
                Text("Taken off your regular income to work out what you can save.")
            }
        }
        .monospacedDigit()
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Income")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.incomes)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add income", systemImage: "plus") { isAdding = true }
            }
        }
        .sheet(isPresented: $isAdding) {
            IncomeFormView(income: nil)
                .fontDesign(.rounded)
        }
        .sheet(item: $openIncome) {
            IncomeFormView(income: $0)
                .fontDesign(.rounded)
        }
        .sheet(isPresented: $isEditingSpending) {
            EverydaySpendingFormView(spending: profiles.first?.everydaySpending)
                .fontDesign(.rounded)
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ items: [Income]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { income in
                    Button { openIncome = income } label: {
                        IncomeRow(income: income, isMainPay: income.id == incomes.mainPay?.id)
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack { IncomesView() }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
