import SwiftUI

/// The logo on the brand colour while the app opens.
/// Starts the same as the system's launch screen, so the two look like one.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isGlowing = false
    let onFinish: () -> Void

    var body: some View {
        ZStack {
            Color.balanceTop
            BrandBackground()
                .opacity(isGlowing ? 1 : 0)
            Image(.launchMark)
                .scaleEffect(isGlowing && !reduceMotion ? 1.12 : 1)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .task {
            withAnimation(.smooth(duration: 0.6)) { isGlowing = true }
            try? await Task.sleep(for: .seconds(0.8))
            withAnimation(.easeOut(duration: 0.3)) { onFinish() }
        }
    }
}
