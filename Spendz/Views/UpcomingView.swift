import SwiftData
import SwiftUI

/// What is still to leave the account this week or this month, day by day.
struct UpcomingView: View {
    @Environment(\.currency) private var currency
    let today: Date

    @Query private var payments: [Payment]
    @State private var period = UpcomingPeriod.week

    var body: some View {
        let upcoming = UpcomingPayments(payments: payments, in: period, from: today)

        NavigationStack {
            List {
                Section {
                    Picker("Period", selection: $period) {
                        ForEach(UpcomingPeriod.allCases) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(.init())
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Still to leave")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(upcoming.total, format: .money(in: currency))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    }
                    .accessibilityElement(children: .combine)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                if upcoming.items.isEmpty {
                    ContentUnavailableView("Nothing left to pay", systemImage: "checkmark.circle")
                        .listRowBackground(Color.clear)
                }
                ForEach(upcoming.days) { day in
                    Section(DueDay.title(for: day.date, today: today)) {
                        ForEach(day.items) { item in
                            NavigationLink(value: item.payment.id) {
                                PaymentRow(payment: item.payment, today: today, subtitle: Text(item.payment.type.title))
                            }
                        }
                    }
                }
            }
            .monospacedDigit()
            .navigationTitle("Upcoming")
            .paymentDestinations(today: today)
        }
    }
}

#Preview {
    UpcomingView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
