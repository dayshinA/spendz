import SwiftData
import SwiftUI

/// What leaves in each of the next 12 months against the income, and how much to set aside for yearly bills.
struct YearAheadView: View {
    @Environment(\.currency) private var currency
    let today: Date

    @Query private var payments: [Payment]
    @Query private var incomes: [Income]

    var body: some View {
        let year = YearAhead(payments: payments, incomes: incomes, from: today)

        List {
            Section {
                HeadlineFigure(
                    title: "Average month",
                    amount: year.monthlyAverage,
                    detail: Text("\(year.total, format: .money(in: currency)) over 12 months")
                )
                .explained(by: .averageMonth(year, currency: currency))
                .listRowBackground(Color.clear)
            }
            Section {
                YearAheadChart(months: year.months)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Counts the real payment dates, including those already paid this month. Orange months cost at least a fifth more than average.")
                    if year.months.contains(where: { $0.income != nil }) {
                        Text("The dashed line is your income. Red months cost more than it. Everyday spending isn't counted.")
                    }
                }
            }
            if !year.yearlyBills.isEmpty {
                Section {
                    LabeledContent("Set aside each month", value: year.monthlySetAside, format: .money(in: currency))
                        .explained(by: .setAside(year))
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
        .headerProminence(.increased)
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Year ahead")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.yearAhead)
    }
}

#Preview {
    NavigationStack { YearAheadView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
