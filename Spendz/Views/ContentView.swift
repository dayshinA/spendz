import SwiftData
import SwiftUI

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
    }

    /// Set on the window, as `preferredColorScheme(nil)` leaves an open sheet in its old mode.
    private func applyAppearance() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for window in scenes.flatMap(\.windows) {
            window.overrideUserInterfaceStyle = appearance.interfaceStyle
        }
    }
}
