import Foundation

/// The tab a tap on a widget opens. iOS hands the link straight to the app, so its scheme isn't registered.
enum WidgetLink: String {
    case home, upcoming

    private static let scheme = "spendz"

    var url: URL? { URL(string: "\(Self.scheme)://\(rawValue)") }

    init?(_ url: URL) {
        guard url.scheme == Self.scheme, let host = url.host() else { return nil }
        self.init(rawValue: host)
    }
}
