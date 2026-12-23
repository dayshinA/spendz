import SwiftUI

/// The panel that explains one step of the guided tour, above or below the step's target.
struct TourCallout: View {
    /// The least height the panel needs. It covers part of a target too large to leave that much.
    @ScaledMetric private var room = 215
    @AccessibilityFocusState private var isTitleFocused: Bool
    let step: TourStep
    let target: CGRect?
    let screen: CGSize
    let onNext: () -> Void
    let onSkip: () -> Void

    private static let maxWidth: CGFloat = 380
    private static let gap: CGFloat = 14
    /// Keeps the panel clear of the status bar and the home indicator.
    private static let margin: CGFloat = 60

    var body: some View {
        VStack(spacing: 0) {
            if let target {
                if isBelow {
                    arrow(at: target.midX)
                    panel
                } else {
                    panel
                    arrow(at: target.midX)
                        .scaleEffect(y: -1)
                }
            } else {
                panel
            }
        }
        .frame(width: width)
        .padding(isBelow ? .top : .bottom, targetInset)
        .padding(isBelow ? .bottom : .top, Self.margin)
        .frame(width: screen.width, height: screen.height, alignment: alignment)
        .task { isTitleFocused = true }
    }

    private var width: CGFloat { min(screen.width - 40, Self.maxWidth) }

    private var isBelow: Bool {
        guard let target else { return false }
        return target.midY < screen.height / 2
    }

    /// How far the panel stays from the edge of the screen on the target's side.
    private var targetInset: CGFloat {
        guard let target else { return Self.margin }
        let clear = (isBelow ? target.maxY : screen.height - target.minY) + Self.gap
        return min(clear, screen.height - Self.margin - room)
    }

    private var alignment: Alignment {
        guard target != nil else { return .center }
        return isBelow ? .top : .bottom
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Scrolls only at text sizes too large for the space.
            ViewThatFits(in: .vertical) {
                words
                ScrollView { words }
            }
            HStack {
                Text("\(step.number) of \(TourStep.allCases.count)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                Spacer()
                if step.next != nil {
                    Button("Skip tour", action: onSkip)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 44)
                }
                Button(action: onNext) {
                    Text(step.next == nil ? "Done" : "Next")
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                // The accent colour is too light behind white text in dark mode.
                .tint(.balanceTop)
            }
            .font(.headline)
        }
        .padding(20)
        .background(.surface, in: .rect(cornerRadius: 24))
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(step.title)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($isTitleFocused)
            Text(step.message)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Points up at the middle of the target, without leaving the panel's straight edge.
    private func arrow(at x: CGFloat) -> some View {
        let offset = x - screen.width / 2
        let limit = width / 2 - 34
        return Triangle()
            .fill(.surface)
            .frame(width: 22, height: 11)
            .offset(x: min(max(offset, -limit), limit))
            .accessibilityHidden(true)
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
