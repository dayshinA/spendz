import SwiftUI

/// Opens the company's page for cancelling in the browser.
struct CancelPageLink: View {
    let url: URL

    var body: some View {
        Link(destination: url) {
            Label("Open cancel page", systemImage: "arrow.up.right.square")
        }
    }
}
