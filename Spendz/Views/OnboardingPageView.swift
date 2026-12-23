import SwiftUI

/// One page of the introduction: an example of the app, then what it shows.
struct OnboardingPageView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 32) {
            // Leaves the room to the words at the largest text sizes.
            if !dynamicTypeSize.isAccessibilitySize {
                example
                    .frame(maxWidth: 320, maxHeight: .infinity)
                    .environment(\.currency, .suggested())
                    .accessibilityHidden(true)
            }
            ScrollView {
                VStack(spacing: 12) {
                    Text(page.title)
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(page.message)
                        .font(.title3)
                        .opacity(0.85)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: dynamicTypeSize.isAccessibilitySize ? .infinity : 210)
        }
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private var example: some View {
        switch page {
        case .payments: payments
        case .whatsLeft: whatsLeft
        case .savings: savings
        }
    }

    private var payments: some View {
        VStack(spacing: 12) {
            row("Rent", .housing, 650)
                .offset(x: -14)
            row("Electricity", .utilities, 84.5)
                .offset(x: 14)
            row("Phone", .phoneAndInternet, 18)
                .offset(x: -14)
            row("Gym", .health, 24.99)
                .offset(x: 14)
        }
    }

    private func row(_ name: LocalizedStringKey, _ category: PaymentCategory, _ amount: Decimal) -> some View {
        HStack(spacing: 12) {
            IconTile(category: category)
            Text(name)
                .font(.headline)
            Spacer()
            ExampleAmount(amount: amount)
        }
        .examplePanel()
    }

    private var whatsLeft: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Left each month")
                    .font(.subheadline.weight(.medium))
                    .opacity(0.85)
                AmountText(1222.51)
            }
            VStack(spacing: 12) {
                share(.housing, 1)
                share(.utilities, 0.4)
                share(.health, 0.25)
                share(.phoneAndInternet, 0.18)
            }
        }
        .examplePanel(padding: 22)
    }

    private func share(_ category: PaymentCategory, _ share: Double) -> some View {
        HStack(spacing: 12) {
            IconTile(category: category, size: 32)
            ShareBar(share: share, fill: category.color.gradient)
        }
    }

    private var savings: some View {
        VStack(spacing: 24) {
            ProgressRing(value: 0.68, lineWidth: 16) {
                VStack(spacing: 6) {
                    Image(systemName: "airplane")
                        .font(.largeTitle)
                    Text("Holiday")
                        .font(.headline)
                }
            }
            .frame(width: 190, height: 190)
            HStack(spacing: 12) {
                IconTile(systemImage: "bell.fill", color: .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Rent")
                        .font(.headline)
                    Text("Leaves in two days")
                        .font(.subheadline)
                        .opacity(0.85)
                }
                Spacer()
            }
            .examplePanel()
        }
    }
}

private struct ExampleAmount: View {
    @Environment(\.currency) private var currency
    let amount: Decimal

    var body: some View {
        Text(amount, format: .money(in: currency))
            .font(.headline)
            .monospacedDigit()
    }
}

private extension View {
    /// A see-through panel for the purple background.
    func examplePanel(padding: CGFloat = 14) -> some View {
        self
            .padding(padding)
            .background(.white.opacity(0.14), in: .rect(cornerRadius: 22))
    }
}
