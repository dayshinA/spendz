import SwiftUI

extension PaymentCategory {
    var systemImage: String {
        switch self {
        case .housing: "house.fill"
        case .utilities: "bolt.fill"
        case .phoneAndInternet: "wifi"
        case .insurance: "shield.fill"
        case .transport: "car.fill"
        case .entertainment: "play.tv.fill"
        case .health: "heart.fill"
        case .finance: "banknote.fill"
        case .giving: "gift.fill"
        case .other: "square.grid.2x2.fill"
        }
    }

    var color: Color {
        switch self {
        case .housing: .blue
        case .utilities: .orange
        case .phoneAndInternet: .cyan
        case .insurance: .indigo
        case .transport: .teal
        case .entertainment: .purple
        case .health: .pink
        case .finance: .green
        case .giving: .red
        case .other: .gray
        }
    }
}
