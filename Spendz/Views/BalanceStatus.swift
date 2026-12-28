import SwiftUI

/// Says that a balance is an estimate, and how long ago the user last gave one.
struct BalanceStatus: View {
    let daysSinceUpdate: Int

    var body: some View {
        switch daysSinceUpdate {
        case 0: Text("Updated today")
        case 1: Text("Estimate, updated yesterday")
        default: Text("Estimate, updated ^[\(daysSinceUpdate) day](inflect: true) ago")
        }
    }
}

extension AccountKind {
    var systemImage: String {
        switch self {
        case .current: "building.columns.fill"
        case .savings: "banknote.fill"
        case .card: "creditcard.fill"
        }
    }
}
