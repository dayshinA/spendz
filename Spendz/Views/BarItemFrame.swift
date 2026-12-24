import UIKit

/// Finds a tab of the system's bar or a toolbar button on the screen. SwiftUI gives no position for a tab, and a wrong one for a toolbar button.
@MainActor
enum BarItemFrame {
    /// Waits briefly for the step's tab to open. Nil if the button can't be found.
    static func find(for step: TourStep) async -> CGRect? {
        for _ in 0..<10 {
            if let frame = frame(for: step) { return frame }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return nil
    }

    private static func frame(for step: TourStep) -> CGRect? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for window in scenes.flatMap(\.windows) {
            guard let tabs: UITabBarController = window.rootViewController?.firstDescendant(),
                  tabs.selectedIndex == AppTab.allCases.firstIndex(of: step.tab)
            else { continue }
            return item(for: step, in: tabs)?.frame(in: window)
        }
        return nil
    }

    private static func item(
        for step: TourStep, in tabs: UITabBarController
    ) -> (any UIPopoverPresentationControllerSourceItem)? {
        switch step {
        case .whatsLeft, .savings, .tools: nil
        case .settings: navigationItem(in: tabs)?.leadingItemGroups.first?.barButtonItems.first
        case .addPayment: navigationItem(in: tabs)?.trailingItemGroups.last?.barButtonItems.last
        case .payments, .upcoming, .insights: tabs.tabBar.selectedItem
        }
    }

    private static func navigationItem(in tabs: UITabBarController) -> UINavigationItem? {
        guard let navigation: UINavigationController = tabs.selectedViewController?.firstDescendant() else { return nil }
        return navigation.topViewController?.navigationItem
    }
}
