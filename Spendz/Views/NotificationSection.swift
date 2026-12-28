import SwiftUI

/// Turns a kind of notification on or off, and says when notifications are blocked.
struct NotificationSection<Options: View>: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    let title: LocalizedStringKey
    let header: LocalizedStringKey
    let footer: LocalizedStringKey
    let blockedFooter: LocalizedStringKey
    @Binding var isOn: Bool
    /// More rows for while it is on.
    @ViewBuilder let options: Options
    @State private var isBlocked = false

    var body: some View {
        Section {
            Toggle(title, isOn: $isOn)
            if isOn {
                options
                if isBlocked {
                    Button("Turn on notifications in Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            openURL(url)
                        }
                    }
                }
            }
        } header: {
            Text(header)
        } footer: {
            if isOn && isBlocked {
                Text(blockedFooter)
                    .foregroundStyle(.red)
            } else {
                Text(footer)
            }
        }
        // Checks again on coming back from Settings.
        .task(id: isOn && scenePhase == .active) {
            guard isOn, scenePhase == .active else { return }
            isBlocked = await !ReminderScheduler.requestPermission()
        }
    }
}
