import SwiftData
import SwiftUI

/// Tries out a price, a savings target or a different pay against the user's own money. Nothing typed here is saved.
struct CalculatorView: View {
    let today: Date

    @Query private var incomes: [Income]
    @Query private var payments: [Payment]
    @Query private var goals: [SavingsGoal]
    @Query private var profiles: [Profile]
    @State private var question = CalculatorQuestion.afford

    var body: some View {
        let calculator = Calculator(
            incomes: incomes, payments: payments, goals: goals,
            everydaySpending: profiles.first?.everydaySpending, today: today
        )

        Form {
            Section {
                Picker("Question", selection: $question) {
                    ForEach(CalculatorQuestion.allCases) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .listRowInsets(.init())
            }
            .listRowBackground(Color.clear)
            .listSectionSpacing(.compact)

            switch question {
            case .afford: AffordSections(calculator: calculator)
            case .save: SaveUpSections(calculator: calculator)
            case .pay: NewPaySections(calculator: calculator)
            }

            Section {} footer: {
                if calculator.now == nil {
                    Text("Add a regular income on Home to compare these numbers with your own money.")
                } else if calculator.everydaySpending == nil {
                    Text("You haven't set your everyday spending, so it isn't taken off. You can add it on Home.")
                }
            }
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Calculator")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.calculator)
    }
}

#Preview {
    NavigationStack { CalculatorView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
