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

    var total: Decimal { items.totalCost }

    init(payments: [Payment], in period: UpcomingPeriod, from now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        guard let end = calendar.dateInterval(of: period.calendarUnit, for: now)?.end else {
            items = []
            return
        }
        items = payments
            .active(on: now, calendar: calendar)
            .due(from: today, to: end, calendar: calendar)
            .soonestFirst()
    }
}

extension [Payment] {
    /// Each date a payment leaves, from `start` up to, but not including, `end`. Goes payment by payment.
    func due(from start: Date, to end: Date, calendar: Calendar) -> [UpcomingPayments.Item] {
        flatMap { payment in
            payment.schedule(calendar: calendar)
                .dates(from: start, to: end)
                .map { UpcomingPayments.Item(payment: payment, date: $0) }
        }
    }
}

extension [Payment] {
    /// Whether any payment that is still active leaves on the day given.
    func hasAnyDue(on now: Date, calendar: Calendar = .current) -> Bool {
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return false }
        return !active(on: now, calendar: calendar).due(from: today, to: tomorrow, calendar: calendar).isEmpty
    }
}

extension [UpcomingPayments.Item] {
    /// What they cost the user together.
    var totalCost: Decimal { reduce(0) { $0 + $1.payment.ownCost } }

    /// By date, then by name.
    func soonestFirst() -> [UpcomingPayments.Item] {
        sorted { ($0.date, $0.payment.name) < ($1.date, $1.payment.name) }
    }
}
