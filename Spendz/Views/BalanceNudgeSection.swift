import SwiftUI

/// Turns the balance notifications on or off, apart from each payment's own reminders.
struct BalanceNudgeSection: View {
    @Bindable var profile: Profile

    var body: some View {
        NotificationSection(
            title: "Remind me to check my balances",
            header: "Balance notifications",
            footer: "At 6 in the evening, before a bill, on payday, or after 10 days without an update. Two a week at most, and none just after an update. Payment reminders are separate.",
            blockedFooter: "Notifications are off for Spendz, so you won't get these.",
            isOn: $profile.hasBalanceNudges
        ) {
            Toggle("Show amounts on the lock screen", isOn: $profile.nudgesShowAmounts)
        }
        .onChange(of: [profile.hasBalanceNudges, profile.nudgesShowAmounts]) { profile.updatedAt = .now }
    }
}
