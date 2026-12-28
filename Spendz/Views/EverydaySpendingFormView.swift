import SwiftData
import SwiftUI

/// Sets what the user spends in a month outside their payments. Saving it empty removes it.
struct EverydaySpendingFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [Profile]
    @State private var text: String
    @State private var account: Account?
    @State private var saveFailed = false

    init(spending: Decimal?) {
        _text = State(initialValue: spending.map { AmountParser.text(for: $0) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AmountField("Everyday spending", text: $text)
                } footer: {
                    Text("Roughly what you spend in a month on food, travel and going out. Leave out anything already in your payments.")
                }
                AccountPicker(title: "Leaves from", selection: $account, kinds: [.current, .card])
            }
            .onAppear { account = profiles.first?.everydaySpendingFrom }
            .screenBackground()
            .navigationTitle("Everyday spending")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.everydaySpending)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!text.isEmpty && AmountParser.parse(text) == nil)
                }
            }
            .failureAlert("Couldn't save your everyday spending", isPresented: $saveFailed)
        }
    }

    private func save() {
        guard let profile = profiles.first else { return }
        profile.everydaySpending = AmountParser.parse(text)
        profile.everydaySpendingFrom = account
        profile.updatedAt = .now
        do {
            try modelContext.saveOrRollback()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}
