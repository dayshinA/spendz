import Foundation
import Testing
@testable import Spendz

@MainActor
struct CancelLinkTests {
    @Test(arguments: [
        ("example.com", "https://example.com"),
        ("  www.example.com/cancel?plan=1 ", "https://www.example.com/cancel?plan=1"),
        ("https://example.com/account", "https://example.com/account"),
        ("http://example.com", "http://example.com"),
    ])
    func readsWebAddresses(text: String, expected: String) {
        #expect(CancelLink.parse(text)?.absoluteString == expected)
    }

    @Test(arguments: [
        "", " ", "netflix", "not a link", "example.", "ftp://example.com", "javascript:alert(1)", "mailto:me@example.com",
    ])
    func rejectsAnythingElse(text: String) {
        #expect(CancelLink.parse(text) == nil)
    }
}
