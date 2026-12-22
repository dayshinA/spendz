import SwiftUI

/// Turns a payment's reminders on or off, and says when notifications are blocked.
struct ReminderSection: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Binding var isOn: Bool
    @State private var isBlocked = false

    var body: some View {
        Section {
            Toggle("Remind me", isOn: $isOn)
            if isOn && isBlocked {
                Button("Turn on notifications in Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        openURL(url)
                    }
                }
            }
        } header: {
            Text("Reminders")
        } footer: {
            if isOn && isBlocked {
                Text("Notifications are off for Spendz, so you won't get this reminder.")
                    .foregroundStyle(.red)
            } else {
                Text("At 9 in the morning, two days before each payment and before a free trial ends, and a week before an end date.")
            }
        }
        // Checks again on coming back from Settings.
        .task(id: isOn && scenePhase == .active) {
            guard isOn, scenePhase == .active else { return }
            isBlocked = await !ReminderScheduler.requestPermission()
        }
    }
}
