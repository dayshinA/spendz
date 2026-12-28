import Foundation

/// The next reminders to schedule, soonest first: two days before each payment and each free trial's end,
/// and a week before a payment's end date.
struct PaymentReminders: Equatable {
    struct Item: Equatable {
        enum Kind: String {
            case payment, trialEnd, end
        }

        let paymentID: UUID
        let kind: Kind
        let name: String
        let amount: Decimal
        /// Nil when the payment isn't shared.
        let ownShare: Decimal?
        /// The day the payment leaves, the trial ends or the payment ends.
        let dueDate: Date
        let remindAt: Date

        /// Stays the same when only the name or amount changes, so the new reminder replaces the old one.
        var id: String { "\(paymentID.uuidString)-\(kind.rawValue)-\(Int(dueDate.timeIntervalSince1970))" }
    }

    /// iOS keeps at most 64 pending notifications for an app.
    static let limit = 64
    private static let hour = 9

    let items: [Item]

    init(payments: [Payment], limit: Int = Self.limit, from now: Date, calendar: Calendar = .current) {
        // Long enough to always reach a yearly payment's next reminder.
        guard let end = calendar.date(byAdding: .month, value: 13, to: now) else {
            items = []
            return
        }
        items = payments
            .active(on: now, calendar: calendar)
            .filter(\.hasReminder)
            .flatMap { payment in
                let trialEnd = payment.trialEndDate.map { calendar.startOfDay(for: $0) }
                let paymentDates = payment.schedule(calendar: calendar).dates(from: now, to: end)
                // A payment on the day its trial ends only needs the trial's reminder.
                var due = paymentDates.filter { $0 != trialEnd }.map { (Item.Kind.payment, $0) }
                if let trialEnd { due.append((.trialEnd, trialEnd)) }
                if let endDate = payment.endDate { due.append((.end, calendar.startOfDay(for: endDate))) }

                return due.compactMap { kind, dueDate -> Item? in
                    guard let day = calendar.date(byAdding: .day, value: -kind.daysBefore, to: dueDate),
                          let remindAt = calendar.date(bySettingHour: Self.hour, minute: 0, second: 0, of: day),
                          remindAt > now
                    else { return nil }
                    return Item(
                        paymentID: payment.id,
                        kind: kind,
                        name: payment.name,
                        amount: payment.amount,
                        ownShare: payment.ownShare,
                        dueDate: dueDate,
                        remindAt: remindAt
                    )
                }
            }
            .sorted { ($0.remindAt, $0.name, $0.id) < ($1.remindAt, $1.name, $1.id) }
            .prefix(limit)
            .map { $0 }
    }
}

private extension PaymentReminders.Item.Kind {
    var daysBefore: Int {
        switch self {
        // Some companies need a day's notice to cancel.
        case .payment, .trialEnd: 2
        // Leaves time to compare deals or renew a contract.
        case .end: 7
        }
    }
}
