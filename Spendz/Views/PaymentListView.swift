import SwiftData
import SwiftUI

struct PaymentListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Payment.name) private var payments: [Payment]
    @State private var isAddingPayment = false
    @State private var editedPayment: Payment?
    @State private var deleteFailed = false

    var body: some View {
        NavigationStack {
            List {
                if !payments.isEmpty {
                    TotalsSection(totals: PaymentTotals(payments: payments))
                }
                Section {
                    ForEach(payments) { payment in
                        Button {
                            editedPayment = payment
                        } label: {
                            PaymentRow(payment: payment)
                        }
                        .foregroundStyle(.primary)
                    }
                    .onDelete(perform: deletePayments)
                }
            }
            .overlay {
                if payments.isEmpty {
                    ContentUnavailableView {
                        Label("No payments yet", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("Add your subscriptions, direct debits, standing orders and bills.")
                    }
                }
            }
            .navigationTitle("Payments")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add payment", systemImage: "plus") {
                        isAddingPayment = true
                    }
                }
            }
            .sheet(isPresented: $isAddingPayment) {
                PaymentFormView()
            }
            .sheet(item: $editedPayment) { payment in
                PaymentFormView(payment: payment)
            }
            .alert("Couldn't delete the payment", isPresented: $deleteFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func deletePayments(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(payments[index])
        }
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            deleteFailed = true
        }
    }
}

#Preview {
    PaymentListView()
        .modelContainer(for: Payment.self, inMemory: true)
}
