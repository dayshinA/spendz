import SwiftData
import SwiftUI

/// How the amount the user can put aside each month is worked out, and whether it covers their goals.
struct AbleToSaveView: View {
    @Environment(\.currency) private var currency
    @Query private var payments: [Payment]
    @Query private var incomes: [Income]
    @Query private var goals: [SavingsGoal]
    @Query private var profiles: [Profile]
    @State private var isEditingSpending = false
    let today: Date

    var body: some View {
        let income = IncomeTotals(incomes: incomes, on: today).monthly
        let everydaySpending = profiles.first?.everydaySpending

        List {
            if let income, let ableToSave = AbleToSave(
                monthlyIncome: income, everydaySpending: everydaySpending,
                payments: payments, goals: goals, from: today
            ) {
                HeadlineFigure(title: "Able to save each month", amount: ableToSave.monthly)
                    .explained(by: .ableToSave(
                        monthlyIncome: income, monthlyCost: PaymentTotals(payments: payments, on: today).monthlyCost,
                        everydaySpending: everydaySpending
                    ))
                    .listRowBackground(Color.clear)
                Section("How it's worked out") {
                    LabeledContent("Income", value: income, format: .money(in: currency))
                    LabeledContent(
                        "Payments",
                        value: -PaymentTotals(payments: payments, on: today).monthlyCost, format: .money(in: currency)
                    )
                    Button { isEditingSpending = true } label: {
                        LabeledContent("Everyday spending") {
                            // Coloured, as it is the only line that can be changed here.
                            Group {
                                if let everydaySpending {
                                    Text(-everydaySpending, format: .money(in: currency))
                                } else {
                                    Text("Add")
                                }
                            }
                            .foregroundStyle(.tint)
                        }
                        .foregroundStyle(Color.primary)
                    }
                }
                goalNotes(ableToSave)
            }
        }
        .monospacedDigit()
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Able to save")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.ableToSave)
        .sheet(isPresented: $isEditingSpending) {
            EverydaySpendingFormView(spending: everydaySpending)
                .fontDesign(.rounded)
        }
    }

    @ViewBuilder
    private func goalNotes(_ ableToSave: AbleToSave) -> some View {
        Section {
            if ableToSave.shortfall > 0 {
                warning("Your goals need \(ableToSave.goalsNeed, format: .money(in: currency)) a month, \(ableToSave.shortfall, format: .money(in: currency)) more than you can save.")
                    .explained(by: .goalsNeed(ableToSave, goals: goals, payments: payments, from: today))
            } else if ableToSave.monthly < 0 {
                warning("Your payments and everyday spending are higher than your income.")
            } else if ableToSave.goalsNeed > 0 {
                Label(
                    "Covers the \(ableToSave.goalsNeed, format: .money(in: currency)) a month your goals need",
                    systemImage: "checkmark.circle.fill"
                )
                .foregroundStyle(.green)
                .explained(by: .goalsNeed(ableToSave, goals: goals, payments: payments, from: today))
            }
            if ableToSave.alreadyFunded > 0 {
                Text("Payments linked to your goals already put aside \(ableToSave.alreadyFunded, format: .money(in: currency)) a month.")
            }
            if ableToSave.hasPastDateGoals {
                Text("Goals past their date aren't counted.")
            }
        }
    }

    private func warning(_ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
    }
}

#Preview {
    NavigationStack { AbleToSaveView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
