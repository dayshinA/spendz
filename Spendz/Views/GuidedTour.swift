import SwiftUI

/// Where the guided tour has got to, and where on the screen the cards and tabs it points at are.
@Observable
final class GuidedTour {
    /// Nil while the tour isn't running.
    var step: TourStep?
    var frames: [TourStep: CGRect] = [:]
}

extension View {
    /// Marks the card that a step of the guided tour points at.
    func tourTarget(_ step: TourStep) -> some View {
        modifier(TourTarget(step: step))
    }
}

private struct TourTarget: ViewModifier {
    /// Optional, as previews have no tour.
    @Environment(GuidedTour.self) private var tour: GuidedTour?
    let step: TourStep

    func body(content: Content) -> some View {
        content
            .id(step)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                tour?.frames[step] = frame
            }
    }
}
