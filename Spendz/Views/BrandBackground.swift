import SwiftUI

/// The purple glow behind the splash screen and the introduction. Dark enough everywhere for white text.
struct BrandBackground: View {
    var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [0.55, 0], [1, 0],
                [0, 0.5], [0.5, 0.45], [1, 0.55],
                [0, 1], [0.45, 1], [1, 1],
            ],
            colors: [
                .balanceTop, .balanceTop, .balanceGlow,
                .balanceBottom, .balanceTop, .balanceTop,
                .balanceBottom, .balanceBottom, .balanceTop,
            ]
        )
    }
}
