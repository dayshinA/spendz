import SwiftUI

/// What is still to leave the account this week and this month. Each row opens the dated list.
struct UpcomingSection: View {
    let payments: [Payment]
    let today: Date

    var body: some View {
        Section("Still to leave") {
            ForEach(UpcomingPeriod.allCases) { period in
                let upcoming = UpcomingPayments(payments: payments, in: period, from: today)
                NavigationLink {
                    UpcomingPaymentsView(period: period, upcoming: upcoming)
                } label: {
                    LabeledContent {
                        Text(upcoming.total, format: .userCurrency)
                    } label: {
                        Text(period.title)
                    }
                }
            }
        }
        .monospacedDigit()
    }
}
