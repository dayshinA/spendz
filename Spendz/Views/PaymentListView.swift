import SwiftData
import SwiftUI

struct PaymentListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Payment.name) private var payments: [Payment]
    @Query(sort: \Income.updatedAt, order: .reverse) private var incomes: [Income]
    @State private var isAddingPayment = false
    @State private var editedPayment: Payment?
    @State private var isEditingIncome = false
    @State private var deleteFailed = false

    var body: some View {
        let totals = PaymentTotals(payments: payments)

        NavigationStack {
            List {
                WhatsLeftSection(
                    income: incomes.first,
                    totals: totals,
                    onEdit: { isEditingIncome = true },
                    onDelete: { delete([$0]) }
                )
                if payments.isEmpty {
                    ContentUnavailableView {
                        Label("No payments yet", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("Add your subscriptions, direct debits, standing orders and bills.")
                    }
                } else {
                    TotalsSection(totals: totals)
                    Section {
                        ForEach(payments) { payment in
                            Button {
                                editedPayment = payment
                            } label: {
                                PaymentRow(payment: payment)
                            }
                            .foregroundStyle(.primary)
                        }
                        .onDelete { offsets in delete(offsets.map { payments[$0] }) }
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
            .sheet(isPresented: $isEditingIncome) {
                IncomeFormView(income: incomes.first)
            }
            .alert("Couldn't delete it", isPresented: $deleteFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func delete(_ models: [any PersistentModel]) {
        for model in models {
            modelContext.delete(model)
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
        .modelContainer(for: [Payment.self, Income.self], inMemory: true)
}
