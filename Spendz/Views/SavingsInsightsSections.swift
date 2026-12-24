import SwiftUI

/// The Insights screen's savings: what was saved each month, how each goal is going, and what cancelling has saved.
struct SavingsInsightsSections: View {
    @Environment(\.currency) private var currency
    let goals: [SavingsGoal]
    let payments: [Payment]
    let today: Date

    var body: some View {
        let entries = goals.flatMap(\.entries)
        let cancelled = CancelledSavings(payments: payments, on: today).amount

        if goals.isEmpty && cancelled == 0 {
            ContentUnavailableView(
                "No savings yet",
                systemImage: "target",
                description: Text("Add a savings goal on Home, or cancel a payment, to see what you save.")
            )
            .listRowBackground(Color.clear)
        }
        if !entries.isEmpty {
            let months = MonthlySavings(entries: entries, monthCount: 6, from: today).months
            Section {
                MonthlySavingsChart(months: months)
            } header: {
                Text("Saved each month")
                    .explained(by: .savedEachMonth(months))
            }
        }
        if !goals.isEmpty {
            goalProgress
        }
        if cancelled > 0 {
            Section {
                HeadlineFigure(title: "Saved so far", amount: cancelled)
                    .explained(by: .cancelled(payments, on: today, currency: currency))
            } header: {
                Text("Saved by cancelling")
            } footer: {
                Text("What your cancelled payments would have cost you by now.")
            }
        }
    }

    private var goalProgress: some View {
        let extraMonthly = FlaggedPayments(payments: payments, on: today).monthlyForGoals

        return Section {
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
                .explained(by: .finishDates(of: goals, extraMonthly: extraMonthly, from: today, currency: currency))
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
