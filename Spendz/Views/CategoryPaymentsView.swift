import SwiftData
import SwiftUI

/// The active payments in one category.
struct CategoryPaymentsView: View {
    @Environment(\.currency) private var currency
    let category: PaymentCategory
    let today: Date

    @Query(sort: \Payment.name) private var payments: [Payment]

    var body: some View {
        let group = payments.active(on: today).filter { $0.category == category }

        List {
            if !group.isEmpty {
                LabeledContent("Monthly cost", value: PaymentTotals(payments: group, on: today).monthlyCost, format: .money(in: currency))
                    .font(.headline)
                    .monospacedDigit()
                    .explained(by: .cost(of: group, on: today, currency: currency))
                Section {
                    ForEach(group) { payment in
                        NavigationLink(value: payment.id) {
                            PaymentRow(payment: payment, today: today)
                        }
                    }
                }
            }
        }
        .overlay {
            if group.isEmpty {
                ContentUnavailableView("No payments in this category", systemImage: category.systemImage)
            }
        }
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle(Text(category.title))
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.categoryPayments)
    }
}
