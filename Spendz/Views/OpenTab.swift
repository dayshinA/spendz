import SwiftUI

/// The tab on screen. SwiftUI can't go back or scroll to the top from outside a tab, so this finds its UIKit controllers.
enum OpenTab {
    /// What tapping the open tab again does in the system's bar: back to the tab's first screen, or to the top of it.
    static func goToStart() {
        for window in UIApplication.shared.allWindows {
            guard let tabs: UITabBarController = window.rootViewController?.firstDescendant(),
                  let navigation: UINavigationController = tabs.selectedViewController?.firstDescendant()
            else { continue }
            if navigation.viewControllers.count > 1 {
                navigation.popToRootViewController(animated: true)
            } else if let scroll = navigation.topViewController.flatMap({ verticalScroll(in: $0.view) }) {
                let bar = navigation.navigationBar
                // Room for the large title, which is folded away while the screen is scrolled.
                let foldedTitle = bar.sizeThatFits(bar.bounds.size).height - bar.bounds.height
                let top = -scroll.adjustedContentInset.top - max(0, foldedTitle)
                scroll.setContentOffset(CGPoint(x: 0, y: top), animated: true)
            }
            return
        }
    }

    private static func verticalScroll(in view: UIView) -> UIScrollView? {
        if let scroll = view as? UIScrollView { return scroll }
        return view.subviews.lazy.compactMap { verticalScroll(in: $0) }.first
    }
}

extension UIApplication {
    /// Shows a view as a sheet over everything, including any sheet already open. Once at most.
    func presentOnTop<Content: View>(_ content: Content) {
        guard var top = allWindows.first(where: \.isKeyWindow)?.rootViewController else { return }
        while let next = top.presentedViewController, !next.isBeingDismissed {
            if next is UIHostingController<Content> { return }
            top = next
        }
        top.present(UIHostingController(rootView: content), animated: true)
    }

    var allWindows: [UIWindow] {
        connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
    }
}

extension UIViewController {
    /// The controller itself or the first one inside it of the type asked for.
    func firstDescendant<Controller: UIViewController>() -> Controller? {
        if let match = self as? Controller { return match }
        return children.lazy.compactMap { $0.firstDescendant() }.first
    }
}
