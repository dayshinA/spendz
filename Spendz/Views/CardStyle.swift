import SwiftUI

extension View {
    /// A rounded panel that stands out from the screen's background.
    func card(padding: CGFloat = 18) -> some View {
        self
            .padding(padding)
            .background(.surface, in: .rect(cornerRadius: 24))
            // Too faint to see in dark mode, where the lighter panel is enough.
            .shadow(color: .balanceBottom.opacity(0.06), radius: 12, y: 4)
    }

    /// Puts a list or form on the app's own background.
    func screenBackground() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(.canvas)
    }
}

/// Shrinks a tappable card slightly while it is pressed.
struct CardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == CardButtonStyle {
    static var card: CardButtonStyle { CardButtonStyle() }
}
