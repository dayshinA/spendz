import Foundation

/// What cancelled payments would have cost by now, had they carried on.
struct CancelledSavings {
    let amount: Decimal

    /// Counts the payment days after each cancellation, up to and including today.
    /// One on the day of the cancellation counts as paid, and nothing is saved after an end date.
    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        amount = payments.reduce(0) { saved, payment in
            guard let cancelledAt = payment.cancelledAt,
                  let start = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: cancelledAt)),
                  let end = calendar.date(byAdding: .day, value: 1, to: today)
            else { return saved }
            let missed = PaymentSchedule(
                firstDate: payment.paymentDate,
                frequency: payment.frequency,
                lastDate: payment.endDate,
                calendar: calendar
            ).dates(from: start, to: end)
            return saved + payment.ownCost * Decimal(missed.count)
        }
    }
}
