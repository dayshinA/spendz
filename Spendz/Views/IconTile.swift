import SwiftUI

/// A symbol on a soft square of its own colour. Decorative, so text beside it must carry the meaning.
struct IconTile: View {
    let systemImage: String
    let color: Color
    @ScaledMetric private var size = 40

    var body: some View {
        Image(systemName: systemImage)
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.15), in: .rect(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}

extension IconTile {
    init(category: PaymentCategory) {
        self.init(systemImage: category.systemImage, color: category.color)
    }
}
