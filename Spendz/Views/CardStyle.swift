import SwiftUI

extension View {
    /// A rounded panel that stands out from the grouped background.
    func card(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    }
}
