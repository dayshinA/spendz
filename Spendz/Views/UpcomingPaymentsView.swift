import SwiftUI

/// Lists each payment still due in the period, with its date.
struct UpcomingPaymentsView: View {
    let period: UpcomingPeriod
    let upcoming: UpcomingPayments

    var body: some View {
        List {
            if !upcoming.items.isEmpty {
                Section {
                    LabeledContent("Total", value: upcoming.total, format: .userCurrency)
                        .font(.headline)
                }
                Section {
                    ForEach(upcoming.items) { item in
                        LabeledContent {
                            Text(item.payment.amount, format: .userCurrency)
                        } label: {
                            Text(item.payment.name)
                            Text(item.date, format: .dateTime.weekday().day().month())
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .monospacedDigit()
        .overlay {
            if upcoming.items.isEmpty {
                ContentUnavailableView("Nothing left to pay", systemImage: "checkmark.circle")
            }
        }
        .navigationTitle(Text(period.title))
        .navigationBarTitleDisplayMode(.inline)
    }
}
