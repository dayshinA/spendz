import Foundation

enum DueDay {
    /// "Today", "Tomorrow", or the weekday and date.
    static func title(for date: Date, today: Date) -> String {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: date).day
        return switch days {
        case 0: String(localized: "Today")
        case 1: String(localized: "Tomorrow")
        default: date.formatted(.dateTime.weekday().day().month())
        }
    }
}
