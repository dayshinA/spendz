import UIKit
import UserNotifications

/// Follows taps on notifications. SwiftUI puts it in the environment, as it is observable.
@Observable
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    /// Set by a tap on a balance notification, until the balances open.
    var wantsBalanceCheck = false

    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // Any later could miss the tap that opened the app.
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        if ReminderScheduler.opensBalances(response.notification) { wantsBalanceCheck = true }
    }
}
