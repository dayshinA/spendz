import SwiftData
import SwiftUI

/// What leaves in each of the next 12 months, and how much to set aside for yearly bills.
struct YearAheadView: View {
    @Environment(\.currency) private var currency
    let today: Date

    @Query private var payments: [Payment]

    var body: some View {
        let year = YearAhead(payments: payments, from: today)

        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Average month")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(year.monthlyAverage, format: .money(in: currency))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Text("\(year.total, format: .money(in: currency)) over 12 months")
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .listRowBackground(Color.clear)
            }
            Section {
                YearAheadChart(months: year.months)
            } footer: {
                Text("Counts the real payment dates, including those already paid this month. Orange months cost at least a fifth more than average.")
            }
            if !year.yearlyBills.isEmpty {
                Section {
                    LabeledContent("Set aside each month", value: year.monthlySetAside, format: .money(in: currency))
                        .font(.headline)
                    ForEach(year.yearlyBills) { bill in
                        NavigationLink(value: bill.payment.id) {
                            PaymentRow(
                                payment: bill.payment,
                                today: today,
                                subtitle: Text(bill.date, format: .dateTime.day().month().year())
                            )
                        }
                    }
                } header: {
                    Text("Yearly bills")
                } footer: {
                    Text("A twelfth of what they cost together. A bill due sooner than a year from now needs more the first time.")
                }
            }
            Section("Month by month") {
                ForEach(year.months) { YearAheadMonthRow(month: $0) }
            }
        }
        .monospacedDigit()
        .navigationTitle("Year ahead")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { YearAheadView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
