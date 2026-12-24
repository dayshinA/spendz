import SwiftData
import SwiftUI

/// Lists each flagged payment with its own saving and a link to its cancel page.
struct FlaggedPaymentsView: View {
    let today: Date

    @Query(sort: \Payment.name) private var payments: [Payment]

    var body: some View {
        let flagged = FlaggedPayments(payments: payments, on: today)

        List(flagged.payments) { payment in
            Section {
                NavigationLink(value: payment.id) {
                    HStack(spacing: 12) {
                        IconTile(category: payment.category)
                        VStack(alignment: .leading) {
                            Text(payment.name)
                                .font(.headline)
                            PaymentFlagsView(payment: payment, today: today)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                SavingRows(payment: payment)
            }
        }
        .monospacedDigit()
        .overlay {
            if flagged.payments.isEmpty {
                ContentUnavailableView("No flagged payments", systemImage: "flag")
            }
        }
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Flagged payments")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.flaggedPayments)
    }
}
