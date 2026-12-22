import Foundation

/// What was put aside in each calendar month, oldest first. Money taken out lowers its month.
struct MonthlySavings {
    struct Month: Identifiable, Equatable {
        let start: Date
        let saved: Decimal

        var id: Date { start }
    }

    /// Ends with the current month. Months without any money logged are zero.
    let months: [Month]

    init(entries: [SavingsEntry], monthCount: Int, from now: Date, calendar: Calendar = .current) {
        let thisMonth = calendar.startOfMonth(for: now)
        let byMonth = Dictionary(grouping: entries) { calendar.startOfMonth(for: $0.date) }
        months = (0..<monthCount).reversed().compactMap { monthsAgo in
            guard let start = calendar.date(byAdding: .month, value: -monthsAgo, to: thisMonth) else { return nil }
            return Month(start: start, saved: byMonth[start, default: []].reduce(0) { $0 + $1.amount })
        }
    }
}

extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        dateInterval(of: .month, for: date)?.start ?? startOfDay(for: date)
    }
}
