import Foundation

/// What cancelled payments would have cost by now, had they carried on.
struct CancelledSavings {
    let amount: Decimal

    /// Counts the payment days after each cancellation, up to and including today.
    /// One on the day of the cancellation counts as paid, and nothing is saved after an end date.
    init(payments: [Payment], on now: Date, calendar: Calendar = .current) {
        amount = payments.reduce(0) { saved, payment in
            saved + payment.ownCost * Decimal(Self.missedCount(of: payment, on: now, calendar: calendar))
        }
    }

    /// How many times the payment would have left since it was cancelled. Zero when it wasn't.
    static func missedCount(of payment: Payment, on now: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        guard let cancelledAt = payment.cancelledAt,
              let start = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: cancelledAt)),
              let end = calendar.date(byAdding: .day, value: 1, to: today)
        else { return 0 }
        return PaymentSchedule(
            firstDate: payment.paymentDate,
            frequency: payment.frequency,
            lastDate: payment.endDate,
            calendar: calendar
        ).dates(from: start, to: end).count
    }
}
