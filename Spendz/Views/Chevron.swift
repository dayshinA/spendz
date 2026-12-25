import SwiftUI

/// Shows that a row opens something, where the system doesn't add its own arrow.
struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.forward")
            .font(.footnote.bold())
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }
}
