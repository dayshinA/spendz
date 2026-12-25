import Foundation
import SwiftData
@testable import Spendz

/// Fixed calendar for tests: UK time, weeks starting on Monday.
extension Calendar {
    static var london: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London")!
        calendar.firstWeekday = 2
        return calendar
    }

    /// Midnight on a "yyyy-MM-dd" day.
    func day(_ text: String) throws -> Date {
        try Date(text, strategy: style.parseStrategy)
    }

    /// Midday on a "yyyy-MM-dd" day, as the app rarely opens at midnight.
    func noon(_ text: String) throws -> Date {
        try day(text).addingTimeInterval(12 * 3600)
    }

    func text(_ date: Date) -> String {
        date.formatted(style)
    }

    private var style: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()
    }
}

extension ModelContainer {
    /// An empty store with every model, gone after the test.
    @MainActor static func inMemory() throws -> ModelContainer {
        try ModelContainer(
            for: Schema(SpendzStore.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }
}
