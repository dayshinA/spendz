import SwiftUI

/// A round-ended bar filled up to a share of its width, from 0 to 1. Decorative, so text beside it must give the figure.
struct ShareBar<Fill: ShapeStyle>: View {
    let share: Double
    let fill: Fill

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(fill)
                // Never narrower than it is tall, which would flatten its ends.
                .frame(width: share > 0 ? max(proxy.size.width * share, proxy.size.height) : 0)
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
