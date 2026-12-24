import SwiftData
import SwiftUI

/// Picks the goal and how much of the one-off money to log towards it.
struct SavingsOfferFormView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let offer: SavingsOffer

    @State private var goalID: UUID?
    @State private var amountText = ""
    @State private var saveFailed = false

    init(offer: SavingsOffer) {
        self.offer = offer
        _goalID = State(initialValue: offer.goals.first?.id)
    }

    private var amount: Decimal? { AmountParser.parse(amountText) }

    private var isTooMuch: Bool { (amount ?? 0) > offer.income.amount }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Goal", selection: $goalID) {
                        ForEach(offer.goals) { Text($0.name).tag($0.id as UUID?) }
                    }
                    AmountField("Amount", text: $amountText)
                } footer: {
                    if isTooMuch {
                        Text("That's more than the \(offer.income.amount, format: .money(in: currency)) you got.")
                            .foregroundStyle(.red)
                    } else {
                        Text("Spendz only keeps a record. Move the money in your bank's app.")
                    }
                }
            }
            .monospacedDigit()
            .screenBackground()
            .navigationTitle("Add to a goal")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.savingsOffer)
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
        guard let amount, let goal = offer.goals.first(where: { $0.id == goalID }) else { return }
        offer.accept(amount, towards: goal)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
