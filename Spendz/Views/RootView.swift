import SwiftData
import SwiftUI

/// The tab bar, and the guided tour over it for a new user.
/// Also keeps today's date and the scheduled reminders up to date for every tab.
struct RootView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.currency) private var currency
    @Environment(\.modelContext) private var modelContext
    /// Optional, as previews have no app delegate.
    @Environment(AppDelegate.self) private var appDelegate: AppDelegate?
    @Query private var payments: [Payment]
    @Query private var accounts: [Account]
    @Query private var incomes: [Income]
    @Query private var profiles: [Profile]
    @State private var selectedTab = AppTab.home
    @State private var today = Date.now
    @State private var tour = GuidedTour()
    @State private var tabBar = TabBarState()
    @State private var bottomInset: CGFloat = 0

    var body: some View {
        let nudges = nudges
        let reminders = PaymentReminders(
            payments: payments, limit: PaymentReminders.limit - nudges.items.count, from: today
        )
        let sync = ReminderSync(
            reminders: reminders, nudges: nudges, nudgesShowAmounts: profiles.first?.nudgesShowAmounts ?? false,
            currency: currency, today: today
        )

        TabView(selection: $selectedTab) {
            tab(.home) {
                HomeView(today: today, selectedTab: $selectedTab)
            }
            tab(.payments) {
                PaymentListView(today: today)
            }
            tab(.upcoming) {
                UpcomingView(today: today)
            }
            tab(.insights) {
                InsightsView(today: today)
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomInset = $0 }
        .overlay(alignment: .bottom) {
            if usesOwnBar {
                SpendzTabBar(
                    selectedTab: $selectedTab,
                    // The tour scrolls Home by itself, and points at the tabs.
                    isShrunk: tabBar.isShrunk && tour.step == nil,
                    onReselect: { OpenTab.goToStart() }
                )
                .padding(.bottom, Self.barMargin)
                .offset(y: barDrop)
                // Fills the screen first, as a view as small as the bar still moves up with the keyboard.
                .frame(maxHeight: .infinity, alignment: .bottom)
                .ignoresSafeArea(.keyboard)
            }
        }
        .environment(tour)
        .environment(tabBar)
        .environment(\.tabBarSpace, usesOwnBar ? SpendzTabBar.height + Self.barMargin - barDrop + 16 : 0)
        .overlay {
            if let step = tour.step {
                TourOverlay(tour: tour, step: step, onFinish: finishTour)
                    .transition(TourFade())
            }
        }
        .onChange(of: profiles.first?.needsTour, initial: true) { _, needsTour in
            if needsTour == true { withAnimation { tour.step = .whatsLeft } }
        }
        .onChange(of: selectedTab) { tabBar.expand() }
        .onChange(of: tour.step) { _, step in
            selectedTab = step?.tab ?? .home
        }
        // Keeps the dated figures right when the day changes, with the app open or in the background.
        .onChange(of: scenePhase) { today = .now }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .now
        }
        .onOpenURL { url in
            // The tour moves between the tabs by itself.
            guard tour.step == nil, let link = WidgetLink(url) else { return }
            selectedTab = link == .upcoming ? .upcoming : .home
        }
        // Once on screen, as the tap may be what opened the app.
        .task(id: appDelegate?.wantsBalanceCheck) { openBalanceCheck() }
        // Runs after any payment or balance changes, and each time the app is opened, to schedule further ahead.
        .task(id: sync) {
            let planned = await ReminderScheduler.sync(
                reminders, nudges, nudgesShowAmounts: sync.nudgesShowAmounts, currency: currency
            )
            if let planned { keepNudgeDates(planned) }
        }
    }

    private static let barMargin: CGFloat = 8

    /// Wide screens, such as an iPad's, keep the system's bar, which suits them better.
    private var usesOwnBar: Bool { horizontalSizeClass == .compact }

    /// Moves the bar down beside the home indicator, like the system's. Phones with a Home button have no space there.
    private var barDrop: CGFloat { min(bottomInset, 21) }

    private func tab(_ tab: AppTab, @ViewBuilder content: () -> some View) -> some TabContent<AppTab> {
        Tab(value: tab) {
            content()
                .toolbarVisibility(usesOwnBar ? .hidden : .automatic, for: .tabBar)
        } label: {
            Label { Text(tab.title) } icon: { Image(systemName: tab.systemImage) }
        }
    }

    private var nudges: BalanceNudges {
        guard let profile = profiles.first, profile.hasBalanceNudges else { return .none }
        return BalanceNudges(
            accounts: accounts, incomes: incomes, payments: payments, sent: profile.nudgeDates, from: today
        )
    }

    private func keepNudgeDates(_ planned: [Date]) {
        guard let profile = profiles.first else { return }
        let dates = BalanceNudges.recent(profile.nudgeDates, on: today) + planned
        guard dates != profile.nudgeDates else { return }
        profile.nudgeDates = dates
        // If this fails, the weekly limit may allow one too many.
        try? modelContext.save()
    }

    /// Not a sheet of this view, as that would close any form already open and lose what was typed.
    private func openBalanceCheck() {
        guard let appDelegate, appDelegate.wantsBalanceCheck else { return }
        appDelegate.wantsBalanceCheck = false
        UIApplication.shared.presentOnTop(
            BalanceCheckView(today: .now)
                .fontDesign(.rounded)
                .environment(tour)
                .environment(\.currency, currency)
                .modelContext(modelContext)
        )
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
        let nudges: BalanceNudges
        let nudgesShowAmounts: Bool
        let currency: Currency
        let today: Date
    }
}

#Preview {
    RootView()
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
