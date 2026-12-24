import SwiftData
import SwiftUI

/// Every active payment by type, then the cancelled and ended ones.
struct PaymentListView: View {
    let today: Date

    @Environment(\.currency) private var currency
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Payment.name) private var payments: [Payment]
    @State private var deleteFailed = false

    var body: some View {
        let active = payments.active(on: today)
        let stopped = payments.filter { !$0.isActive(on: today) }

        NavigationStack {
            List {
                if !payments.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            TotalsRow(totals: PaymentTotals(payments: payments, on: today))
                            CalculationButton(showsTitle: true) { .cost(of: payments, on: today, currency: currency) }
                                .padding(.leading, 14)
                        }
                            // Room above and below, so that the row doesn't cut off the tiles' shadows.
                            .listRowInsets(.init(top: 12, leading: 0, bottom: 12, trailing: 0))
                            .listRowBackground(Color.clear)
                    }
                }
                ForEach(PaymentType.allCases) { type in
                    let group = active.filter { $0.type == type }
                    if !group.isEmpty {
                        Section {
                            rows(group)
                        } header: {
                            Text(type.pluralTitle)
                        }
                    }
                }
                if !stopped.isEmpty {
                    let saved = CancelledSavings(payments: stopped, on: today).amount
                    Section {
                        rows(stopped)
                    } header: {
                        Text("Cancelled and ended")
                    } footer: {
                        if saved > 0 {
                            Text("Cancelling has saved you \(saved, format: .money(in: currency)) so far.")
                                .explained(by: .cancelled(stopped, on: today, currency: currency))
                        }
                    }
                }
            }
            .headerProminence(.increased)
            .screenBackground()
            .shrinksTabBar()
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

    private func rows(_ group: [Payment]) -> some View {
        ForEach(group) { payment in
            NavigationLink(value: payment.id) {
                PaymentRow(payment: payment, today: today)
            }
        }
        .onDelete { offsets in delete(offsets.map { group[$0] }) }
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
