import SwiftUI

/// Whether the tab bar is shrunk, shared between the bar and the screens that scroll.
@Observable
final class TabBarState {
    private(set) var isShrunk = false
    /// Changes on every frame of a scroll, so views only follow `isShrunk`.
    @ObservationIgnored private var shrink = TabBarShrink()

    func scroll(to position: CGFloat, end: CGFloat) {
        shrink.scroll(to: position, end: end)
        update()
    }

    /// Back to full size, for a newly opened screen.
    func expand() {
        shrink = TabBarShrink()
        update()
    }

    private func update() {
        if isShrunk != shrink.isShrunk { isShrunk = shrink.isShrunk }
    }
}

extension EnvironmentValues {
    /// The space the tab bar needs at the bottom of a screen. Always for its full size, so nothing jumps as it shrinks.
    @Entry var tabBarSpace: CGFloat = 0
}

extension View {
    /// Shrinks the tab bar as this list or scroll view scrolls down, and lets its end scroll clear of the bar.
    /// For every screen inside a tab.
    func shrinksTabBar() -> some View {
        modifier(ShrinksTabBar())
    }
}

private struct ShrinksTabBar: ViewModifier {
    /// Optional, as previews have no tab bar.
    @Environment(TabBarState.self) private var tabBar: TabBarState?
    @Environment(\.tabBarSpace) private var tabBarSpace

    func body(content: Content) -> some View {
        content
            // On the list itself, as a navigation stack doesn't pass on padding from outside it.
            .safeAreaPadding(.bottom, tabBarSpace)
            .onScrollGeometryChange(for: Scroll.self) { geometry in
                Scroll(
                    position: geometry.contentOffset.y + geometry.contentInsets.top,
                    end: geometry.contentSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom
                        - geometry.containerSize.height
                )
            } action: { _, scroll in
                tabBar?.scroll(to: scroll.position, end: scroll.end)
            }
            .onAppear { tabBar?.expand() }
    }

    private struct Scroll: Equatable {
        let position: CGFloat
        let end: CGFloat
    }
}
