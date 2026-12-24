import SwiftData
import SwiftUI

/// Every savings goal with its progress, and a button to add one.
struct SavingsGoalsView: View {
    @Query(sort: \SavingsGoal.name) private var goals: [SavingsGoal]
    @State private var isAddingGoal = false
    let today: Date

    var body: some View {
        List(goals) { goal in
            NavigationLink {
                SavingsGoalDetailView(goalID: goal.id, today: today)
            } label: {
                SavingsGoalRow(goal: goal, today: today)
            }
        }
        .overlay {
            if goals.isEmpty {
                ContentUnavailableView {
                    Label("No savings goals yet", systemImage: "target")
                } description: {
                    Text("Tap + to add something you're saving for.")
                }
            }
        }
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Savings goals")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.savingsGoals)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add goal", systemImage: "plus") { isAddingGoal = true }
            }
        }
        .sheet(isPresented: $isAddingGoal) {
            SavingsGoalFormView(today: today)
                .fontDesign(.rounded)
        }
    }
}
