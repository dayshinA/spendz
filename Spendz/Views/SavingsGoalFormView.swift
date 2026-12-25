import SwiftData
import SwiftUI

/// Adds a savings goal, or edits an existing one. Edits stay in the form until Save.
struct SavingsGoalFormView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Payment.name) private var payments: [Payment]

    private let goal: SavingsGoal?
    private let today: Date
    private let earliestDate: Date

    @State private var name: String
    @State private var targetText: String
    @State private var draft: SavingsPlanFields.Draft
    @State private var fundedBy: Payment?
    @State private var saveFailed = false

    /// A new goal can start with the target and plan tried out in the calculator.
    init(goal: SavingsGoal? = nil, target: Decimal? = nil, plan: SavingsPlan? = nil, today: Date) {
        self.goal = goal
        self.today = today
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        var plannedDate = goal?.targetDate
        var monthlyAmount = goal?.monthlyAmount
        switch plan {
        case .by(let date): plannedDate = date
        case .monthly(let amount): monthlyAmount = amount
        case nil: break
        }
        let date = plannedDate ?? calendar.date(byAdding: .year, value: 1, to: today) ?? today
        // A date that has passed stays valid, so the goal's other fields can still be edited.
        earliestDate = min(tomorrow, date)
        _name = State(initialValue: goal?.name ?? "")
        _targetText = State(initialValue: (goal?.target ?? target).map { AmountParser.text(for: $0) } ?? "")
        _draft = State(initialValue: .init(
            kind: monthlyAmount == nil ? .date : .monthly, date: date,
            monthlyText: monthlyAmount.map { AmountParser.text(for: $0) } ?? ""
        ))
        _fundedBy = State(initialValue: goal?.fundedBy)
    }

    private var trimmedName: String {
        name.trimmed
    }

    /// Keeps the chosen payment in the list after it has been cancelled or has ended.
    private var choices: [Payment] {
        payments.filter { $0.isActive(on: today) || $0 == goal?.fundedBy }
    }

    private var target: Decimal? { AmountParser.parse(targetText) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledField("Name", text: $name)
                    AmountField("Target", text: $targetText)
                }
                Section {
                    SavingsPlanFields(draft: $draft, earliestDate: earliestDate)
                } footer: {
                    Text("Choose one and Spendz works out the other.")
                }
                if !choices.isEmpty {
                    Section {
                        Picker("Paid in by", selection: $fundedBy) {
                            Text("Not set").tag(nil as Payment?)
                            ForEach(choices) { payment in
                                Text("\(payment.name), \(payment.ownCost, format: .money(in: currency))")
                                    .tag(payment as Payment?)
                            }
                        }
                    } footer: {
                        Text("If one of your payments already goes towards this goal, such as a standing order into savings, choose it so the money isn't counted twice.")
                    }
                }
                if let target, let plan = draft.plan {
                    Section("Your plan") {
                        SavingsPlanRows(progress: SavingsProgress(
                            target: target, saved: goal?.saved ?? 0, plan: plan, from: today
                        ))
                    }
                }
            }
            .monospacedDigit()
            .screenBackground()
            .navigationTitle(goal == nil ? "New goal" : "Edit goal")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.goalForm)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty || target == nil || draft.plan == nil)
                }
            }
            .failureAlert("Couldn't save the goal", isPresented: $saveFailed)
        }
    }

    private func save() {
        guard let target, let plan = draft.plan else { return }
        if let goal {
            goal.name = trimmedName
            goal.target = target
            goal.plan = plan
            goal.fundedBy = fundedBy
            goal.updatedAt = .now
        } else {
            let goal = SavingsGoal(name: trimmedName, target: target, plan: plan)
            modelContext.insert(goal)
            goal.fundedBy = fundedBy
        }
        do {
            try modelContext.saveOrRollback()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

#Preview {
    SavingsGoalFormView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
