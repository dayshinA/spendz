import SwiftData
import SwiftUI

/// Whether today's balance lasts until payday. The balance is typed each time and never saved, as an old one misleads.
struct PaydayForecastView: View {
    @Environment(\.currency) private var currency
    let today: Date

    @Query private var incomes: [Income]
    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var balanceText = ""
    @State private var isOverdrawn = false
    @State private var todayHasLeft = false

    var body: some View {
        let mainPay = incomes.mainPay

        Form {
            if let mainPay, PayPeriod(income: mainPay, on: today) != nil {
                Section {
                    AmountField("Balance today", text: $balanceText)
                    Toggle("I'm overdrawn", isOn: $isOverdrawn)
                    if hasPaymentsToday {
                        Toggle("Today's payments have left", isOn: $todayHasLeft)
                    }
                } footer: {
                    Text("Add up all the accounts you pay from. It isn't saved, so type it again next time.")
                }
                if let balance = AmountParser.parse(balanceText, allowsZero: true), let forecast = PaydayForecast(
                    balance: isOverdrawn ? -balance : balance, incomes: incomes, payments: payments,
                    everydaySpending: profiles.first?.everydaySpending, todayHasLeft: todayHasLeft, from: today
                ) {
                    results(forecast)
                }
            } else {
                ContentUnavailableView {
                    Label("When's payday?", systemImage: "calendar.badge.plus")
                } description: {
                    Text(mainPay == nil
                        ? "Add a regular income on Home, or choose which one is your main pay, then come back."
                        : "Add the payday of your main pay on Home, then come back.")
                }
                .listRowBackground(Color.clear)
            }
        }
        .monospacedDigit()
        .headerProminence(.increased)
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .shrinksTabBar()
        .navigationTitle("Until payday")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.paydayForecast)
    }

    private var hasPaymentsToday: Bool {
        payments.active(on: today).contains {
            $0.schedule().nextDate(from: today).map { Calendar.current.isDate($0, inSameDayAs: today) } ?? false
        }
    }

    @ViewBuilder
    private func results(_ forecast: PaydayForecast) -> some View {
        let lowestDay = DueDay.title(for: forecast.lowest.date, today: today)

        Section {
            HeadlineFigure(
                title: "Lowest point",
                amount: forecast.lowest.balance,
                detail: Text("\(lowestDay), with payday on \(forecast.nextPayday, format: .dateTime.weekday().day().month())")
            )
            .explained(by: .lowestPoint(forecast, currency: currency))
            if let short = forecast.firstShort {
                Label(
                    "You'd be up to \(forecast.shortfall, format: .money(in: currency)) short, starting \(DueDay.title(for: short.date, today: today)).",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .foregroundStyle(.orange)
            } else {
                Label("You'd make it to payday", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            PaydayForecastChart(forecast: forecast)
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if profiles.first?.everydaySpending == nil {
                    Text("You haven't set your everyday spending, so only payments are taken off. You can add it on Home.")
                } else {
                    Text("Your everyday spending is spread evenly over the days until payday.")
                }
                if incomes.contains(where: { $0.isRegular && PayPeriod(income: $0, on: today) == nil }) {
                    Text("A regular income with no payday isn't counted.")
                }
            }
        }
        let busyDays = forecast.days.filter { !$0.payments.isEmpty || $0.moneyIn > 0 }
        if !busyDays.isEmpty {
            Section("Payments and money in") {
                ForEach(busyDays) { PaydayForecastRow(day: $0, today: today) }
            }
        }
    }
}

#Preview {
    NavigationStack { PaydayForecastView(today: .now) }
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
