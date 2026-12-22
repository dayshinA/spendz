import SwiftUI

/// The wide button at the bottom of each setup screen.
struct SetupButton: View {
    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        // The accent colour is too light behind white text in dark mode.
        .tint(.balanceTop)
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }
}
