import SwiftData
import SwiftUI

/// Every payment, grouped by type.
struct PaymentListView: View {
    let today: Date

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Payment.name) private var payments: [Payment]
    @State private var deleteFailed = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(PaymentType.allCases) { type in
                    let group = payments.filter { $0.type == type }
                    if !group.isEmpty {
                        Section {
                            ForEach(group) { payment in
                                NavigationLink(value: payment.id) {
                                    PaymentRow(payment: payment, today: today)
                                }
                            }
                            .onDelete { offsets in delete(offsets.map { group[$0] }) }
                        } header: {
                            Text(type.pluralTitle)
                        }
                    }
                }
            }
            .overlay {
                if payments.isEmpty {
                    ContentUnavailableView {
                        Label("No payments yet", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("Tap + to add your subscriptions, direct debits, standing orders and bills.")
                    }
                }
            }
            .navigationTitle("Payments")
            .toolbar {
                ToolbarItem(placement: .primaryAction) { AddPaymentButton() }
            }
            .paymentDestinations(today: today)
            .alert("Couldn't delete it", isPresented: $deleteFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func delete(_ payments: [Payment]) {
        do {
            try modelContext.deleteAndSave(payments)
        } catch {
            deleteFailed = true
        }
    }
}

#Preview {
    PaymentListView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
