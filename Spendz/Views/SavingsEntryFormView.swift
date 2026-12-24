import SwiftData
import SwiftUI

/// Logs money put towards a goal, or taken out of it.
struct SavingsEntryFormView: View {
    enum Direction: String, Identifiable {
        case add, takeOut

        var id: Self { self }
    }

    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let goal: SavingsGoal
    let direction: Direction

    @State private var amountText = ""
    @State private var date = Date.now
    @State private var saveFailed = false

    private var amount: Decimal? { AmountParser.parse(amountText) }

    private var isTooMuch: Bool {
        guard direction == .takeOut, let amount else { return false }
        return amount > goal.saved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Amount") {
                        TextField("Amount", text: $amountText)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                } footer: {
                    if isTooMuch {
                        Text("You have \(goal.saved, format: .money(in: currency)) saved for this goal.")
                            .foregroundStyle(.red)
                    } else {
                        Text("Spendz only keeps a record. Move the money in your bank's app.")
                    }
                }
            }
            .monospacedDigit()
            .screenBackground()
            .navigationTitle(direction == .add ? "Add money" : "Take money out")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.logMoney)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(amount == nil || isTooMuch)
                }
            }
            .alert("Couldn't save it", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func save() {
        guard let amount else { return }
        goal.log(direction == .add ? amount : -amount, on: date)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
