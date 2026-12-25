import SwiftUI

/// Works out the monthly amount or the date for a savings target, and can turn it into a goal.
struct SaveUpSections: View {
    @Environment(\.currency) private var currency
    let calculator: Calculator

    @State private var targetText = ""
    @State private var draft: SavingsPlanFields.Draft
    @State private var isAddingGoal = false

    init(calculator: Calculator) {
        self.calculator = calculator
        let today = calculator.today
        let date = Calendar.current.date(byAdding: .month, value: 6, to: today) ?? today
        _draft = State(initialValue: .init(date: date))
    }

    var body: some View {
        Section("How long to save?") {
            AmountField("Target", text: $targetText)
            SavingsPlanFields(draft: $draft, earliestDate: earliestDate)
        }
        if let target = AmountParser.parse(targetText), let plan = draft.plan {
            result(target: target, plan: plan)
        }
    }

    private var earliestDate: Date {
        Calendar.current.date(byAdding: .day, value: 1, to: calculator.today) ?? calculator.today
    }

    private func result(target: Decimal, plan: SavingsPlan) -> some View {
        let result = calculator.saving(target, plan: plan)
        return Section {
            SavingsPlanRows(progress: result.progress)
            if let now = calculator.now, let shortfall = result.shortfall {
                LabeledContent("Able to save each month", value: now.ableToSave.monthly, format: .money(in: currency))
                if now.ableToSave.goalsNeed > 0 {
                    LabeledContent("Your other goals need", value: now.ableToSave.goalsNeed, format: .money(in: currency))
                }
                Group {
                    if shortfall > 0 {
                        StatusLabel(.warning, "You'd be \(shortfall, format: .money(in: currency)) a month short.")
                    } else {
                        StatusLabel(.good, "This fits what you can save")
                    }
                }
                .explained(by: .newGoal(needs: result.progress.monthlyNeeded, now: now.ableToSave))
            }
            Button("Make this a savings goal", systemImage: "target") { isAddingGoal = true }
                // On the button, as a section would give every one of its rows a sheet.
                .sheet(isPresented: $isAddingGoal) {
                    SavingsGoalFormView(target: target, plan: plan, today: calculator.today)
                        .fontDesign(.rounded)
                }
                // Once saved it is one of the other goals, so leaving it here would count it twice.
                .onChange(of: calculator.goals.count) { old, new in
                    if new > old { targetText = "" }
                }
        } header: {
            Text("Your plan")
        }
    }
}
