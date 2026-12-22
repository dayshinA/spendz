import Foundation

/// What is still to leave the account from today to the end of the calendar week or month, soonest first.
struct UpcomingPayments {
    /// One payment on one date. A weekly payment has several in a month.
    struct Item: Identifiable {
        struct ID: Hashable {
            let paymentID: UUID
            let date: Date
        }

        let payment: Payment
        let date: Date

        var id: ID { ID(paymentID: payment.id, date: date) }
    }

    /// Everything due on one date.
    struct Day: Identifiable {
        let date: Date
        let items: [Item]

        var id: Date { date }
    }

    let items: [Item]

    /// The items grouped by date, soonest first.
    var days: [Day] {
        Dictionary(grouping: items, by: \.date)
            .map { Day(date: $0.key, items: $0.value) }
            .sorted { $0.date < $1.date }
    }

    var total: Decimal { items.reduce(0) { $0 + $1.payment.amount } }

    init(payments: [Payment], in period: UpcomingPeriod, from now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        guard let end = calendar.dateInterval(of: period.calendarUnit, for: now)?.end else {
            items = []
            return
        }
        items = payments
            .flatMap { payment in
                PaymentSchedule(firstDate: payment.paymentDate, frequency: payment.frequency, calendar: calendar)
                    .dates(from: today, to: end)
                    .map { Item(payment: payment, date: $0) }
            }
            .sorted { ($0.date, $0.payment.name) < ($1.date, $1.payment.name) }
    }
}
