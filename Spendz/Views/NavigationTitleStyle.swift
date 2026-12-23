import UIKit

/// Rounds the navigation titles to match the rest of the text, which `fontDesign` doesn't reach.
@MainActor
enum NavigationTitleStyle {
    static func apply() {
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: roundedBold(.largeTitle)]
        bar.titleTextAttributes = [.font: roundedBold(.headline)]
    }

    private static func roundedBold(_ style: UIFont.TextStyle) -> UIFont {
        let base = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style)
        let descriptor = base.withDesign(.rounded)?.withSymbolicTraits(.traitBold) ?? base
        return UIFont(descriptor: descriptor, size: 0)
    }
}
