import SwiftUI

/// A white symbol on a rounded tile. Decorative, so text beside it must carry the meaning.
struct IconTile: View {
    let systemImage: String
    let color: Color
    @ScaledMetric private var size: CGFloat

    init(systemImage: String, color: Color, size: CGFloat = 42) {
        self.systemImage = systemImage
        self.color = color
        _size = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: .rect(cornerRadius: size * 0.32))
            .accessibilityHidden(true)
    }
}

extension IconTile {
    init(category: PaymentCategory, size: CGFloat = 42) {
        self.init(systemImage: category.systemImage, color: category.color, size: size)
    }
}
