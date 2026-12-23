import SwiftUI

extension IncomeTag {
    var systemImage: String {
        switch self {
        case .work: "briefcase.fill"
        case .sideJob: "hammer.fill"
        case .family: "figure.2.and.child.holdinghands"
        case .benefits: "building.columns.fill"
        case .gift: "gift.fill"
        case .other: "square.grid.2x2.fill"
        }
    }

    var color: Color {
        switch self {
        case .work: .blue
        case .sideJob: .orange
        case .family: .purple
        case .benefits: .teal
        case .gift: .pink
        case .other: .gray
        }
    }
}

extension IconTile {
    init(tag: IncomeTag) {
        self.init(systemImage: tag.systemImage, color: tag.color)
    }
}
