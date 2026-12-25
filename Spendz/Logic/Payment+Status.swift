import Foundation

extension Payment {
    /// Whether it still costs money. The end date is the last day it can leave the account.
    func isActive(on now: Date, calendar: Calendar = .current) -> Bool {
        cancelledAt == nil && !hasEnded(on: now, calendar: calendar)
    }

    func hasEnded(on now: Date, calendar: Calendar = .current) -> Bool {
        guard let endDate else { return false }
        return calendar.startOfDay(for: endDate) < calendar.startOfDay(for: now)
    }

    /// The day it was cancelled or ends, whichever is first. Nil when it carries on.
    func stopDay(calendar: Calendar = .current) -> Date? {
        [cancelledAt, endDate].compactMap { $0 }.min().map { calendar.startOfDay(for: $0) }
    }

    /// The dates it leaves the account, up to the day it was cancelled or ends.
    func schedule(calendar: Calendar = .current) -> PaymentSchedule {
        PaymentSchedule(
            firstDate: paymentDate,
            frequency: frequency,
            lastDate: stopDay(calendar: calendar),
            calendar: calendar
        )
    }
}

extension [Payment] {
    /// Leaves out cancelled payments and those past their end date.
    func active(on now: Date, calendar: Calendar = .current) -> [Payment] {
        filter { $0.isActive(on: now, calendar: calendar) }
    }
}
