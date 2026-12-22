import Foundation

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

    func text(_ date: Date) -> String {
        date.formatted(style)
    }

    private var style: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()
    }
}
