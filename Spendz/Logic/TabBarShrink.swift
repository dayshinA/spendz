import CoreGraphics

/// Decides from scrolling whether the tab bar is shrunk: smaller on the way down, full size on the way up and at the top.
struct TabBarShrink {
    /// How far a scroll has to go one way before the bar changes, so that a small wobble doesn't.
    static let threshold: CGFloat = 24

    private(set) var isShrunk = false
    /// Where the current direction started. Infinite until the first scroll of a screen.
    private var turningPoint = CGFloat.infinity

    /// Takes the distance from the top, and the furthest it can go. Both can be passed briefly while the screen bounces.
    mutating func scroll(to position: CGFloat, end: CGFloat) {
        let position = min(position, end)
        guard position > 0 else {
            isShrunk = false
            turningPoint = 0
            return
        }
        turningPoint = isShrunk ? max(turningPoint, position) : min(turningPoint, position)
        if abs(position - turningPoint) > Self.threshold {
            isShrunk.toggle()
            turningPoint = position
        }
    }
}
