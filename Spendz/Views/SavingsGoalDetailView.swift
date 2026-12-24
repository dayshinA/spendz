import SwiftData
import SwiftUI

/// One goal's progress, plan and logged money, with buttons to log more, edit or delete it.
struct SavingsGoalDetailView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    /// Looked up by id, so the screen closes safely once the goal is deleted.
    @Query private var matches: [SavingsGoal]
    @State private var logging: SavingsEntryFormView.Direction?
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var deleteFailed = false

    private let today: Date

    init(goalID: UUID, today: Date) {
        self.today = today
        _matches = Query(filter: #Predicate { $0.id == goalID })
    }

    var body: some View {
        List {
            if let goal = matches.first {
                let progress = SavingsProgress(goal: goal, from: today)
                header(goal, progress)
                Section {
                    SavingsPlanRows(progress: progress)
                    if let payment = goal.fundedBy {
                        LabeledContent("Paid in by", value: payment.name)
                    }
                }
                Section {
                    Button("Add money", systemImage: "plus.circle.fill") { logging = .add }
                    Button("Take money out", systemImage: "minus.circle.fill") { logging = .takeOut }
                        .disabled(goal.saved <= 0)
                }
                if !goal.entries.isEmpty {
                    history(goal)
                }
                deleteSection(goal)
            }
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Goal")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.goalDetail)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { isEditing = true }
                    .disabled(matches.isEmpty)
            }
        }
        .sheet(isPresented: $isEditing) {
            SavingsGoalFormView(goal: matches.first, today: today)
                .fontDesign(.rounded)
        }
        .sheet(item: $logging) { direction in
            if let goal = matches.first {
                SavingsEntryFormView(goal: goal, direction: direction)
                    .fontDesign(.rounded)
            }
        }
        .alert("Couldn't delete it", isPresented: $deleteFailed) {
        } message: {
            Text("Please try again.")
        }
        .onChange(of: matches.isEmpty) { _, isGone in
            if isGone { dismiss() }
        }
    }

    private func header(_ goal: SavingsGoal, _ progress: SavingsProgress) -> some View {
        Section {
            VStack(spacing: 16) {
                Text(goal.name)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                ProgressRing(value: progress.share, lineWidth: 16) {
                    VStack(spacing: 2) {
                        AmountText(goal.saved)
                        Text("saved of \(goal.target, format: .money(in: currency))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    // The ring stays the same size, so larger text would run over it.
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .padding(28)
                }
                .frame(width: 220, height: 220)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        }
        .listRowBackground(Color.clear)
    }

    private func history(_ goal: SavingsGoal) -> some View {
        Section("Logged") {
            ForEach(goal.history) { entry in
                LabeledContent {
                    Text(abs(entry.amount), format: .money(in: currency))
                } label: {
                    Text(entry.amount < 0 ? "Taken out" : "Added")
                    Text(entry.date, format: .dateTime.day().month().year())
                }
                .accessibilityElement(children: .combine)
                .swipeActions {
                    // Without this money, the goal would have had more taken out than was put in.
                    if goal.saved >= entry.amount {
                        Button("Delete", role: .destructive) { delete(entry) }
                    }
                }
            }
        }
    }

    private func deleteSection(_ goal: SavingsGoal) -> some View {
        Section {
            Button("Delete goal", role: .destructive) { isConfirmingDelete = true }
                .confirmationDialog(
                    "Delete \(goal.name)?", isPresented: $isConfirmingDelete, titleVisibility: .visible
                ) {
                    Button("Delete", role: .destructive) { delete(goal) }
                } message: {
                    Text("This removes the goal and its logged money from Spendz. Your real savings aren't touched.")
                }
        }
    }

    private func delete(_ model: any PersistentModel) {
        do {
            try modelContext.deleteAndSave([model])
        } catch {
            deleteFailed = true
        }
    }
}
