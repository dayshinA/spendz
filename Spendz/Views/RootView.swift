import SwiftData
import SwiftUI

/// The tab bar. Also keeps today's date and the scheduled reminders up to date for every tab.
struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.currency) private var currency
    @Query private var payments: [Payment]
    @State private var selectedTab = AppTab.home
    @State private var today = Date.now

    var body: some View {
        let reminders = PaymentReminders(payments: payments, from: today)

        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house.fill", value: .home) {
                HomeView(today: today, selectedTab: $selectedTab)
            }
            Tab("Payments", systemImage: "creditcard.fill", value: .payments) {
                PaymentListView(today: today)
            }
            Tab("Upcoming", systemImage: "calendar", value: .upcoming) {
                UpcomingView(today: today)
            }
            Tab("Insights", systemImage: "chart.bar.fill", value: .insights) {
                InsightsView(today: today)
            }
        }
        // Keeps the dated figures right when the day changes, with the app open or in the background.
        .onChange(of: scenePhase) { today = .now }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .now
        }
        // Runs after any payment changes, and each time the app is opened, to schedule further ahead.
        .task(id: ReminderSync(reminders: reminders, currency: currency, today: today)) {
            await ReminderScheduler.sync(reminders, currency: currency)
        }
    }

    /// Includes the time, so that reminders are scheduled again once notifications are allowed in Settings.
    private struct ReminderSync: Equatable {
        let reminders: PaymentReminders
        let currency: Currency
        let today: Date
    }
}

#Preview {
    RootView()
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
