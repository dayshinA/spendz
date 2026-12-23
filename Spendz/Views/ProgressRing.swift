import SwiftUI

/// Progress as a ring around its content. Decorative, so text beside it must give the figure.
struct ProgressRing<Content: View>: View {
    let value: Double
    let lineWidth: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Circle()
                .stroke(.green.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: value)
                .stroke(.green.gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy, value: value)
            content
        }
        .padding(lineWidth / 2)
    }
}
