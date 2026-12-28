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

    /// For the middle of a sentence: "today", "tomorrow", "on Thursday", or "on Thu 14 Jan" from a week ahead.
    static func phrase(for date: Date, today: Date) -> String {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: date).day ?? 0
        return switch days {
        case 0: String(localized: "today")
        case 1: String(localized: "tomorrow")
        case 2...6: String(localized: "on \(date.formatted(.dateTime.weekday(.wide)))")
        default: String(localized: "on \(date.formatted(.dateTime.weekday().day().month()))")
        }
    }
}
