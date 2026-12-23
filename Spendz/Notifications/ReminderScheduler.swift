import Foundation
import UserNotifications

/// Keeps the notifications waiting on this phone the same as the reminders the payments need.
enum ReminderScheduler {
    /// Asks for permission the first time. After that, returns the user's current choice without asking.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func sync(_ reminders: PaymentReminders, currency: Currency) async {
        let center = UNUserNotificationCenter.current()
        let wanted = Set(reminders.items.map(\.id))
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        // A newer sync cancels this one, and must not be overwritten by it.
        guard !Task.isCancelled else { return }
        // Removes first, so the new ones stay under the system's limit.
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { !wanted.contains($0) })

        for item in reminders.items {
            guard !Task.isCancelled else { return }
            // Fails when notifications are off. The form tells the user, and the next sync tries again.
            try? await center.add(request(for: item, currency: currency))
        }
    }

    static func removeAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private static func request(for item: PaymentReminders.Item, currency: Currency) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = item.name
        content.body = body(for: item, currency: currency)
        content.sound = .default
        // Date parts rather than an instant, so it stays at 9:00 if the phone changes time zone.
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.remindAt)
        return UNNotificationRequest(
            identifier: item.id,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        )
    }

    private static func body(for item: PaymentReminders.Item, currency: Currency) -> String {
        let amount = item.amount.formatted(.money(in: currency))
        let share = item.ownShare?.formatted(.money(in: currency))
        let day = item.dueDate.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return switch item.kind {
        case .payment:
            if let share {
                // Someone else's account may pay the rest, so this doesn't say which account it leaves.
                String(localized: "\(amount) is due on \(day). Your share is \(share).")
            } else {
                String(localized: "\(amount) leaves your account on \(day).")
            }
        case .trialEnd: String(localized: "Your free trial ends on \(day). Cancel before then to avoid paying \(share ?? amount).")
        case .end: String(localized: "This payment ends on \(day).")
        }
    }
}
