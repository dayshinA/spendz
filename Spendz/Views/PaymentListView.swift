import SwiftData
import SwiftUI

struct PaymentListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Payment.name) private var payments: [Payment]
    @Query(sort: \Income.updatedAt, order: .reverse) private var incomes: [Income]
    @State private var today = Date.now
    @State private var isAddingPayment = false
    @State private var editedPayment: Payment?
    @State private var isEditingIncome = false
    @State private var deleteFailed = false

    var body: some View {
        let totals = PaymentTotals(payments: payments)
        let flagged = FlaggedPayments(payments: payments)
        let reminders = PaymentReminders(payments: payments, from: today)

        NavigationStack {
            List {
                WhatsLeftSection(
                    income: incomes.first,
                    totals: totals,
                    payments: payments,
                    today: today,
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
                    UpcomingSection(payments: payments, today: today)
                    TotalsSection(totals: totals, payments: payments)
                    if !flagged.payments.isEmpty {
                        FlaggedSection(flagged: flagged)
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
        // Keeps the dated figures right when the day changes, with the app open or in the background.
        .onChange(of: scenePhase) { today = .now }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .now
        }
        // Runs after any payment changes, and each time the app is opened, to schedule further ahead.
        .task(id: ReminderSync(reminders: reminders, today: today)) {
            await ReminderScheduler.sync(reminders)
        }
    }

    /// Includes the time, so that reminders are scheduled again once notifications are allowed in Settings.
    private struct ReminderSync: Equatable {
        let reminders: PaymentReminders
        let today: Date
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
