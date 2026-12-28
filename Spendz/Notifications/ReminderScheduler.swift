import Foundation
import UserNotifications

/// Keeps the notifications waiting on this phone the same as the payment reminders and balance nudges needed.
enum ReminderScheduler {
    private static let opensBalancesKey = "opensBalances"

    /// Whether tapping a notification opens the balances, rather than only the app.
    static func opensBalances(_ notification: UNNotification) -> Bool {
        notification.request.content.userInfo[opensBalancesKey] as? Bool ?? false
    }

    /// Asks for permission the first time. After that, returns the user's current choice without asking.
    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Returns when the nudges will be sent, or nil if a newer sync took over. Empty while notifications are off.
    static func sync(
        _ reminders: PaymentReminders, _ nudges: BalanceNudges, nudgesShowAmounts: Bool, currency: Currency
    ) async -> [Date]? {
        let center = UNUserNotificationCenter.current()
        let wanted = Set(reminders.items.map(\.id) + nudges.items.map(\.id))
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        // A newer sync cancels this one, and must not be overwritten by it.
        guard !Task.isCancelled else { return nil }
        // Removes first, so the new ones stay under the system's limit.
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { !wanted.contains($0) })

        var planned: [Date] = []
        for item in nudges.items {
            guard !Task.isCancelled else { return nil }
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body(showsAmounts: nudgesShowAmounts, currency: currency)
            content.userInfo = [opensBalancesKey: true]
            do {
                let request = request(item.id, content, at: item.sendAt)
                #if DEBUG
                try await center.add(planned.isEmpty ? early(request) : request)
                #else
                try await center.add(request)
                #endif
                planned.append(item.sendAt)
            } catch {}
        }
        for item in reminders.items {
            guard !Task.isCancelled else { return nil }
            // Fails when notifications are off. The form tells the user, and the next sync tries again.
            try? await center.add(request(for: item, currency: currency))
        }
        return Task.isCancelled ? nil : planned
    }

    static func removeAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    private static func request(for item: PaymentReminders.Item, currency: Currency) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = item.name
        content.body = body(for: item, currency: currency)
        return request(item.id, content, at: item.remindAt)
    }

    private static func request(
        _ id: String, _ content: UNMutableNotificationContent, at date: Date
    ) -> UNNotificationRequest {
        content.sound = .default
        // Date parts rather than an instant, so it stays at 9:00 if the phone changes time zone.
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        )
    }

    #if DEBUG
    /// Sends the next nudge after `-nudgeDelay` seconds instead of on its day, to try one out.
    private static func early(_ request: UNNotificationRequest) -> UNNotificationRequest {
        let delay = UserDefaults.standard.double(forKey: "nudgeDelay")
        guard delay > 0 else { return request }
        return UNNotificationRequest(
            identifier: request.identifier, content: request.content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        )
    }
    #endif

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
