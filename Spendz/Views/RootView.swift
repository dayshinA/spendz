import SwiftData
import SwiftUI

/// The tab bar, and the guided tour over it for a new user. Also keeps today's date and the scheduled reminders up to date for every tab.
struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.currency) private var currency
    @Environment(\.modelContext) private var modelContext
    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var selectedTab = AppTab.home
    @State private var today = Date.now
    @State private var tour = GuidedTour()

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
        .environment(tour)
        .overlay {
            if let step = tour.step {
                TourOverlay(tour: tour, step: step, onFinish: finishTour)
                    .transition(TourFade())
            }
        }
        .onChange(of: profiles.first?.needsTour, initial: true) { _, needsTour in
            if needsTour == true { withAnimation { tour.step = .whatsLeft } }
        }
        .onChange(of: tour.step) { _, step in
            selectedTab = step?.tab ?? .home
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

    private func finishTour() {
        withAnimation { tour.step = nil }
        guard let profile = profiles.first else { return }
        profile.needsTour = false
        profile.updatedAt = .now
        // If this fails, the tour is only shown once more.
        try? modelContext.save()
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
