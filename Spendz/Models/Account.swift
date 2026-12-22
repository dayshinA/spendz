import Foundation
import SwiftData

/// A bank account or card that payments leave from.
@Model
final class Account {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""
    /// Deleting an account keeps its payments, with no account chosen.
    @Relationship(deleteRule: .nullify, inverse: \Payment.paidFrom)
    private(set) var payments: [Payment] = []

    init(name: String) {
        self.name = name
    }
}
