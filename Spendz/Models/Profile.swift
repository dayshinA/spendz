import Foundation
import SwiftData

/// The person using the app. Created at the end of the first-start setup, so there is none before it.
@Model
final class Profile {
    var id: UUID = UUID()
    var updatedAt: Date = Date.now
    var name: String = ""

    init(name: String) {
        self.name = name
    }
}
