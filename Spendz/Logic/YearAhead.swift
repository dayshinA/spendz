import Foundation

/// What leaves the account in each of 12 calendar months, starting with all of the current one,
/// and what to set aside for the yearly bills.
struct YearAhead {
    struct Month: Identifiable {
        let start: Date
        /// Soonest first.
        let items: [UpcomingPayments.Item]
        let total: Decimal
        /// Costs at least a fifth more than the average month. A fifth weekly payment alone isn't enough.
        let isExpensive: Bool

        var id: Date { start }

        /// The quarterly and yearly payments, which are what set one month apart from another.
        var occasionalPayments: [Payment] {
            items.map(\.payment).filter { [.quarterly, .yearly].contains($0.frequency) }
        }
    }

    let months: [Month]
    let total: Decimal
    /// The yearly payments that still have a date to come, soonest first.
    let yearlyBills: [UpcomingPayments.Item]

    var monthlyAverage: Decimal { total / 12 }

    /// A twelfth of what the yearly bills cost together.
    var monthlySetAside: Decimal {
        yearlyBills.reduce(0) { $0 + $1.payment.ownCost } / 12
    }

    init(payments: [Payment], from now: Date, calendar: Calendar = .current) {
        let active = payments.active(on: now, calendar: calendar)
        let thisMonth = calendar.startOfMonth(for: now)
        let starts = (0...12).compactMap { calendar.date(byAdding: .month, value: $0, to: thisMonth) }

        let itemsByMonth = zip(starts, starts.dropFirst()).map { start, end in
            let items = active
                .flatMap { payment in
                    payment.schedule(calendar: calendar)
                        .dates(from: start, to: end)
                        .map { UpcomingPayments.Item(payment: payment, date: $0) }
                }
                .sorted { ($0.date, $0.payment.name) < ($1.date, $1.payment.name) }
            return (start: start, items: items, total: items.reduce(Decimal.zero) { $0 + $1.payment.ownCost })
        }
        let total = itemsByMonth.reduce(Decimal.zero) { $0 + $1.total }

        self.total = total
        months = itemsByMonth.map { month in
            // The same as total >= average * 1.2, without dividing.
            let isExpensive = month.total > 0 && month.total * 10 >= total
            return Month(start: month.start, items: month.items, total: month.total, isExpensive: isExpensive)
        }
        yearlyBills = active
            .filter { $0.frequency == .yearly }
            .compactMap { payment in
                payment.schedule(calendar: calendar).nextDate(from: now)
                    .map { UpcomingPayments.Item(payment: payment, date: $0) }
            }
            .sorted { ($0.date, $0.payment.name) < ($1.date, $1.payment.name) }
    }
}
