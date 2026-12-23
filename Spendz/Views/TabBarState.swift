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

extension View {
    /// Shrinks the tab bar as this list or scroll view scrolls down. For every screen inside a tab.
    func shrinksTabBar() -> some View {
        modifier(ShrinksTabBar())
    }
}

private struct ShrinksTabBar: ViewModifier {
    /// Optional, as previews have no tab bar.
    @Environment(TabBarState.self) private var tabBar: TabBarState?

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Scroll.self) { geometry in
                Scroll(
                    position: geometry.contentOffset.y + geometry.contentInsets.top,
                    end: geometry.contentSize.height - geometry.containerSize.height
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
