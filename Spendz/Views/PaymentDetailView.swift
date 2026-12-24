import SwiftData
import SwiftUI

/// Everything about one payment, with buttons to edit it, mark it as cancelled or delete it.
struct PaymentDetailView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    /// Looked up by id, so the screen closes safely if the payment is deleted from another tab.
    @Query private var matches: [Payment]
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var deleteFailed = false
    @State private var isCancelling = false
    @State private var restoreFailed = false

    private let today: Date

    init(paymentID: UUID, today: Date) {
        self.today = today
        _matches = Query(filter: #Predicate { $0.id == paymentID })
    }

    var body: some View {
        List {
            if let payment = matches.first {
                header(payment)
                details(payment)
                if payment.cancelledAt != nil {
                    cancelled(payment)
                } else if payment.isActive(on: today) {
                    if payment.isFlagged {
                        savings(payment)
                    }
                    Section {
                        Button("Mark as cancelled") { isCancelling = true }
                    }
                }
                if !payment.priceChanges.isEmpty {
                    PriceHistorySection(history: payment.priceHistory)
                }
                Section {
                    Button("Delete payment", role: .destructive) { isConfirmingDelete = true }
                        .confirmationDialog(
                            "Delete \(payment.name)?", isPresented: $isConfirmingDelete, titleVisibility: .visible
                        ) {
                            Button("Delete", role: .destructive) { delete(payment) }
                        } message: {
                            Text("This removes it from Spendz only. It doesn't cancel the payment.")
                        }
                }
            }
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .scrollContentBackground(.hidden)
        .background { background }
        .shrinksTabBar()
        .navigationTitle("Payment")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.paymentDetail)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { isEditing = true }
                    .disabled(matches.isEmpty)
            }
        }
        .sheet(isPresented: $isEditing) {
            PaymentFormView(payment: matches.first)
                .fontDesign(.rounded)
        }
        .sheet(isPresented: $isCancelling) {
            if let payment = matches.first {
                CancelPaymentView(payment: payment)
                    .fontDesign(.rounded)
            }
        }
        .alert("Couldn't save the change", isPresented: $restoreFailed) {
        } message: {
            Text("Please try again.")
        }
        .alert("Couldn't delete it", isPresented: $deleteFailed) {
        } message: {
            Text("Please try again.")
        }
        .onChange(of: matches.isEmpty) { _, isGone in
            if isGone { dismiss() }
        }
    }

    /// A glow of the category's colour behind the header.
    private var background: some View {
        ZStack(alignment: .top) {
            Color.canvas
            if let category = matches.first?.category {
                LinearGradient(colors: [category.color.opacity(0.28), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 380)
            }
        }
        .ignoresSafeArea()
    }

    private func header(_ payment: Payment) -> some View {
        Section {
            VStack(spacing: 8) {
                IconTile(category: payment.category, size: 72)
                Text(payment.name)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                AmountText(payment.amount)
                Text(payment.frequency.title)
                    .foregroundStyle(.secondary)
                PaymentFlagsView(payment: payment, today: today)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        }
        .listRowBackground(Color.clear)
    }

    private func details(_ payment: Payment) -> some View {
        Section {
            if let ownShare = payment.ownShare {
                LabeledContent("Your share", value: ownShare, format: .money(in: currency))
            }
            if payment.isActive(on: today), let next = payment.schedule().nextDate(from: today) {
                LabeledContent("Next payment", value: DueDay.title(for: next, today: today))
            }
            if payment.frequency != .monthly {
                LabeledContent(
                    "Monthly cost",
                    value: PaymentTotals(amount: payment.ownCost, frequency: payment.frequency).monthlyCost,
                    format: .money(in: currency)
                )
                .explained(by: cost(of: payment))
            }
            LabeledContent("Type") { Text(payment.type.title) }
            LabeledContent("Category") { Text(payment.category.title) }
            if let account = payment.paidFrom {
                LabeledContent("Account", value: account.name)
            }
            if payment.isActive(on: today) {
                LabeledContent("Reminder") { Text(payment.hasReminder ? "On" : "Off") }
            }
            if !payment.notes.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes")
                    Text(payment.notes)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func cost(of payment: Payment) -> Calculation {
        .cost(name: payment.name, amount: payment.ownCost, frequency: payment.frequency, currency: currency)
    }

    private func savings(_ payment: Payment) -> some View {
        Section("If you cancel it") {
            SavingRows(payment: payment)
        }
    }

    private func cancelled(_ payment: Payment) -> some View {
        Section {
            LabeledContent(
                "Saved since cancelling",
                value: CancelledSavings(payments: [payment], on: today).amount,
                format: .money(in: currency)
            )
            .explained(by: .cancelled([payment], on: today, currency: currency))
            Button("Undo cancellation") { restore(payment) }
        }
    }

    private func restore(_ payment: Payment) {
        payment.cancelledAt = nil
        payment.updatedAt = .now
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            restoreFailed = true
        }
    }

    private func delete(_ payment: Payment) {
        do {
            try modelContext.deleteAndSave([payment])
        } catch {
            deleteFailed = true
        }
    }
}
