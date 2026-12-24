import SwiftData
import SwiftUI

/// Asks when a payment was cancelled, then keeps it as history.
struct CancelPaymentView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let payment: Payment

    @State private var date = Date.now
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Cancelled on", selection: $date, in: ...Date.now, displayedComponents: .date)
                    if let cancelURL = payment.cancelURL {
                        CancelPageLink(url: cancelURL)
                    }
                } footer: {
                    Text("This only records it in Spendz. Cancel it with the company or your bank first.")
                }
            }
            .screenBackground()
            .navigationTitle("Mark as cancelled")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.cancelPayment)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
            .alert("Couldn't save the change", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func save() {
        payment.cancelledAt = date
        payment.updatedAt = .now
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
