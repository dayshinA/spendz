import SwiftUI

/// Turns a payment's reminders on or off.
struct ReminderSection: View {
    @Binding var isOn: Bool

    var body: some View {
        NotificationSection(
            title: "Remind me",
            header: "Reminders",
            footer: "At 9 in the morning, two days before each payment and before a free trial ends, and a week before an end date.",
            blockedFooter: "Notifications are off for Spendz, so you won't get this reminder.",
            isOn: $isOn
        ) {}
    }
}
