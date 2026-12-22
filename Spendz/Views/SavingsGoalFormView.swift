import SwiftData
import SwiftUI

/// Adds a savings goal, or edits an existing one. Edits stay in the form until Save.
struct SavingsGoalFormView: View {
    private enum PlanKind: Hashable {
        case date, monthly
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let goal: SavingsGoal?
    private let today: Date
    private let earliestDate: Date

    @State private var name: String
    @State private var targetText: String
    @State private var planKind: PlanKind
    @State private var date: Date
    @State private var monthlyText: String
    @State private var saveFailed = false

    init(goal: SavingsGoal? = nil, today: Date) {
        self.goal = goal
        self.today = today
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let date = goal?.targetDate ?? calendar.date(byAdding: .year, value: 1, to: today) ?? today
        // A date that has passed stays valid, so the goal's other fields can still be edited.
        earliestDate = min(tomorrow, date)
        _name = State(initialValue: goal?.name ?? "")
        _targetText = State(initialValue: goal.map { AmountParser.text(for: $0.target) } ?? "")
        _planKind = State(initialValue: goal?.monthlyAmount == nil ? .date : .monthly)
        _date = State(initialValue: date)
        _monthlyText = State(initialValue: goal?.monthlyAmount.map { AmountParser.text(for: $0) } ?? "")
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var target: Decimal? { AmountParser.parse(targetText) }

    private var plan: SavingsPlan? {
        switch planKind {
        case .date: .by(date)
        case .monthly: AmountParser.parse(monthlyText).map { .monthly($0) }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Name") {
                        TextField("Name", text: $name)
                            .multilineTextAlignment(.trailing)
                    }
                    amountField("Target", text: $targetText)
                }
                Section {
                    Picker("Plan by", selection: $planKind) {
                        Text("Date").tag(PlanKind.date)
                        Text("Monthly amount").tag(PlanKind.monthly)
                    }
                    .pickerStyle(.segmented)
                    switch planKind {
                    case .date:
                        DatePicker("Save it by", selection: $date, in: earliestDate..., displayedComponents: .date)
                    case .monthly:
                        amountField("Save each month", text: $monthlyText)
                    }
                } footer: {
                    Text("Choose one and Spendz works out the other.")
                }
                if let target, let plan {
                    Section("Your plan") {
                        SavingsPlanRows(progress: SavingsProgress(
                            target: target, saved: goal?.saved ?? 0, plan: plan, from: today
                        ))
                    }
                }
            }
            .monospacedDigit()
            .navigationTitle(goal == nil ? "New goal" : "Edit goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty || target == nil || plan == nil)
                }
            }
            .alert("Couldn't save the goal", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func amountField(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField(title, text: text)
                .multilineTextAlignment(.trailing)
                .keyboardType(.decimalPad)
        }
    }

    private func save() {
        guard let target, let plan else { return }
        if let goal {
            goal.name = trimmedName
            goal.target = target
            goal.plan = plan
            goal.updatedAt = .now
        } else {
            modelContext.insert(SavingsGoal(name: trimmedName, target: target, plan: plan))
        }
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}

#Preview {
    SavingsGoalFormView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
