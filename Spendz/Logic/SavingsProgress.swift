import Foundation

/// How far along a goal is, what it still needs each month and when it will be reached.
struct SavingsProgress {
    let target: Decimal
    let saved: Decimal
    let plan: SavingsPlan
    /// How much of the target is saved, from 0 to 1.
    let share: Double
    let remaining: Decimal
    /// Rounded up to the penny, so saving it every month always reaches the target.
    let monthlyNeeded: Decimal
    /// The months left to save in, or how many the monthly amount takes. Nil when it takes over 100 years.
    let months: Int?
    /// Nil once the target is reached, or when it is more than 100 years away.
    let finishDate: Date?
    /// Whether the chosen date has gone by without reaching the target.
    let isPastDate: Bool

    var isReached: Bool { remaining == 0 }

    init(target: Decimal, saved: Decimal, plan: SavingsPlan, from now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let remaining = max(target - saved, 0)
        self.target = target
        self.saved = saved
        self.plan = plan
        self.remaining = remaining
        share = target > 0 ? min(max(NSDecimalNumber(decimal: saved / target).doubleValue, 0), 1) : 1

        switch plan {
        case .by(let date):
            let day = calendar.startOfDay(for: date)
            let months = Self.months(from: today, to: day, calendar: calendar)
            self.months = months
            monthlyNeeded = (remaining / Decimal(months)).rounded(scale: 2, .up)
            finishDate = remaining > 0 ? day : nil
            isPastDate = remaining > 0 && day < today
        case .monthly(let amount):
            monthlyNeeded = min(amount, remaining)
            isPastDate = false
            months = Self.months(toSave: remaining, at: amount)
            finishDate = months
                .flatMap { calendar.date(byAdding: .month, value: $0, to: today) }
        }
    }

    /// How many months saving this much takes. Nil when nothing is left to save, or it takes over 100 years.
    static func months(toSave remaining: Decimal, at monthlyAmount: Decimal) -> Int? {
        guard remaining > 0, monthlyAmount > 0 else { return nil }
        let months = (remaining / monthlyAmount).rounded(scale: 0, .up)
        return months <= 1200 ? NSDecimalNumber(decimal: months).intValue : nil
    }

    /// The months left to save in, counting a part month as one. Never less than one.
    private static func months(from today: Date, to day: Date, calendar: Calendar) -> Int {
        let whole = calendar.dateComponents([.month], from: today, to: day).month ?? 0
        guard let reached = calendar.date(byAdding: .month, value: whole, to: today) else { return max(whole, 1) }
        return max(reached < day ? whole + 1 : whole, 1)
    }
}

extension SavingsProgress {
    init(goal: SavingsGoal, from now: Date, calendar: Calendar = .current) {
        self.init(target: goal.target, saved: goal.saved, plan: goal.plan, from: now, calendar: calendar)
    }
}
