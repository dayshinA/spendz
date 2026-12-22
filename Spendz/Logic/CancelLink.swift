import Foundation

enum CancelLink {
    /// Reads a typed web address, adding https:// when it is left out. Returns nil unless it is a web page.
    static func parse(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let address = trimmed.contains("://") ? trimmed : "https://\(trimmed)"
        guard let components = URLComponents(string: address, encodingInvalidCharacters: false),
              let scheme = components.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = components.host, host.contains("."), !host.hasPrefix("."), !host.hasSuffix("."),
              components.user == nil
        else { return nil }
        return components.url
    }
}
