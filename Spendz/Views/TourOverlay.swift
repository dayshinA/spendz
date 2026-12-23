import SwiftUI

/// Dims the screen except for the step's target, and explains the target in a small panel next to it.
struct TourOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let tour: GuidedTour
    let step: TourStep
    let onFinish: () -> Void

    /// Follows `step` once the step's target has been found, so that nothing points at the wrong place.
    @State private var shown: Shown?

    var body: some View {
        GeometryReader { screen in
            let target = target(in: screen)
            ZStack {
                Spotlight(hole: target ?? CGRect(x: screen.size.width / 2, y: screen.size.height / 2, width: 0, height: 0))
                    .fill(.black.opacity(0.65), style: FillStyle(eoFill: true))
                    // The dimming alone is hard to see in dark mode.
                    .stroke(.white.opacity(target == nil ? 0 : 0.6), lineWidth: 2)
                    .accessibilityHidden(true)
                if let shown {
                    TourCallout(step: shown.step, target: target, screen: screen.size, onNext: goOn, onSkip: onFinish)
                        // A new panel for each step, so that it fades in next to its own target.
                        .id(shown.step)
                        // Any larger and there is no room for both the panel and its target.
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .transition(.opacity)
                }
            }
            // Nothing under the tour can be tapped, not even the part that shows through.
            .contentShape(.rect)
            .onTapGesture {}
            // Asked for again when the screen turns.
            .task(id: Request(step: step, size: screen.size)) {
                let hasFrame = step.pointsAtCard || tour.frames[step] != nil
                let barItem = hasFrame ? nil : await BarItemFrame.find(for: step)
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.35)) {
                    shown = Shown(step: step, barItem: barItem)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onFinish)
    }

    private func target(in screen: GeometryProxy) -> CGRect? {
        guard let shown, let frame = shown.barItem ?? tour.frames[shown.step] else { return nil }
        let origin = screen.frame(in: .global).origin
        return frame.offsetBy(dx: -origin.x, dy: -origin.y).insetBy(dx: -6, dy: -6)
    }

    private func goOn() {
        guard let next = step.next else { return onFinish() }
        tour.step = next
    }

    private struct Shown {
        let step: TourStep
        let barItem: CGRect?
    }

    private struct Request: Equatable {
        let step: TourStep
        let size: CGSize
    }
}

/// Fades the tour, and lets taps through to the app as soon as it starts to close.
struct TourFade: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .allowsHitTesting(phase.isIdentity)
    }
}

/// The whole screen with a rounded hole in it, for filling with the even-odd rule.
private struct Spotlight: Shape {
    var hole: CGRect

    var animatableData: CGRect.AnimatableData {
        get { hole.animatableData }
        set { hole.animatableData = newValue }
    }

    func path(in rect: CGRect) -> Path {
        // Larger than the screen, so that only the hole's outline shows.
        var path = Path(rect.insetBy(dx: -10, dy: -10))
        path.addRoundedRect(in: hole, cornerSize: CGSize(width: radius, height: radius), style: .continuous)
        return path
    }

    /// Round for a button, and close to a card's own corners for a card.
    private var radius: CGFloat { min(hole.width / 2, hole.height / 2, 34) }
}
