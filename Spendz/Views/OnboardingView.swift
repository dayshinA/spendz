import SwiftData
import SwiftUI

/// What the app does, in three pages, then the setup. Shown whenever there is no profile.
struct OnboardingView: View {
    @State private var page = OnboardingPage.payments
    @State private var isSettingUp = false

    var body: some View {
        if isSettingUp {
            WelcomeView()
                .transition(.opacity)
        } else {
            intro
                .transition(.opacity)
        }
    }

    private var intro: some View {
        VStack(spacing: 24) {
            Button("Skip", action: startSetup)
                .font(.headline)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal, 24)
            TabView(selection: $page) {
                ForEach(OnboardingPage.allCases) { OnboardingPageView(page: $0) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            dots
            Button(action: goOn) {
                Text(page == .last ? "Get started" : "Next")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(.white)
            .foregroundStyle(.balanceBottom)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .foregroundStyle(.white)
        .background { BrandBackground().ignoresSafeArea() }
        // Keeps the status bar readable on the purple.
        .preferredColorScheme(.dark)
    }

    private var dots: some View {
        HStack(spacing: 8) {
            ForEach(OnboardingPage.allCases) { item in
                Capsule()
                    .fill(.white.opacity(item == page ? 1 : 0.35))
                    .frame(width: item == page ? 24 : 8, height: 8)
            }
        }
        .animation(.snappy, value: page)
        .accessibilityHidden(true)
    }

    private func goOn() {
        if let next = page.next {
            withAnimation { page = next }
        } else {
            startSetup()
        }
    }

    private func startSetup() {
        withAnimation { isSettingUp = true }
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
