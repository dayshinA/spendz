import SwiftData
import SwiftUI
import WidgetKit

/// The splash screen, then the introduction and setup until there is a profile, or the app once there is one.
struct ContentView: View {
    @Query private var profiles: [Profile]
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.system
    @State private var isShowingSplash = true

    init() {
        // Not in the app's own init, where it is early enough to lose the accent colour.
        NavigationTitleStyle.apply()
    }

    var body: some View {
        Group {
            if let profile = profiles.first {
                RootView()
                    .environment(\.currency, profile.currency)
            } else {
                OnboardingView()
            }
        }
        .fontDesign(.rounded)
        .overlay {
            if isShowingSplash {
                SplashView { isShowingSplash = false }
                    .transition(.opacity)
                    // The app below is ready, so taps go straight to it.
                    .allowsHitTesting(false)
            }
        }
        .onChange(of: appearance, initial: true) { applyAppearance() }
        // Here rather than in the app itself, so that deleting the Spendz account empties the widgets too.
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Set on the window, as `preferredColorScheme(nil)` leaves an open sheet in its old mode.
    private func applyAppearance() {
        for window in UIApplication.shared.allWindows {
            window.overrideUserInterfaceStyle = appearance.interfaceStyle
        }
    }
}
