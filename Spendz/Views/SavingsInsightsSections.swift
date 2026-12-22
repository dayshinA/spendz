import SwiftUI

/// The Insights tab's savings: what was saved each month, and how each goal is going.
struct SavingsInsightsSections: View {
    @Environment(\.currency) private var currency
    let goals: [SavingsGoal]
    let payments: [Payment]
    let today: Date

    var body: some View {
        let entries = goals.flatMap(\.entries)
        let extraMonthly = FlaggedPayments(payments: payments, on: today).monthlyForGoals

        if !entries.isEmpty {
            Section("Saved each month") {
                MonthlySavingsChart(months: MonthlySavings(entries: entries, monthCount: 6, from: today).months)
            }
        }
        Section {
            ForEach(goals) { goal in
                NavigationLink {
                    SavingsGoalDetailView(goalID: goal.id, today: today)
                } label: {
                    SavingsInsightRow(
                        name: goal.name,
                        insight: SavingsInsight(goal: goal, extraMonthly: extraMonthly, from: today)
                    )
                }
            }
        } header: {
            Text("Savings goals")
        } footer: {
            VStack(alignment: .leading, spacing: 8) {
                Text("Dates go by what you logged in the last three full months. A goal's first month isn't counted.")
                if extraMonthly > 0 {
                    Text("Cancelling your flagged payments frees up \(extraMonthly, format: .money(in: currency)) a month. Each goal shows what it would gain from all of it.")
                }
            }
        }
    }
}
