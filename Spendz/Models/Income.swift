import Foundation
import SwiftData

/// What the user earns each month. The app keeps at most one.
@Model
final class Income {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var monthlyAmount: Decimal = Decimal.zero

    init(monthlyAmount: Decimal) {
        self.monthlyAmount = monthlyAmount
    }
}
