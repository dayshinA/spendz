import Foundation

/// How far along a goal is, what it still needs each month and when it will be reached.
struct SavingsProgress {
    /// How much of the target is saved, from 0 to 1.
    let share: Double
    let remaining: Decimal
    /// Rounded up to the penny, so saving it every month always reaches the target.
    let monthlyNeeded: Decimal
    /// Nil once the target is reached, or when it is more than 100 years away.
    let finishDate: Date?
    /// Whether the chosen date has gone by without reaching the target.
    let isPastDate: Bool

    var isReached: Bool { remaining == 0 }

    init(target: Decimal, saved: Decimal, plan: SavingsPlan, from now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let remaining = max(target - saved, 0)
        self.remaining = remaining
        share = target > 0 ? min(max(NSDecimalNumber(decimal: saved / target).doubleValue, 0), 1) : 1

        switch plan {
        case .by(let date):
            let day = calendar.startOfDay(for: date)
            let months = Self.months(from: today, to: day, calendar: calendar)
            monthlyNeeded = (remaining / Decimal(months)).roundedUp(scale: 2)
            finishDate = remaining > 0 ? day : nil
            isPastDate = remaining > 0 && day < today
        case .monthly(let amount):
            monthlyNeeded = min(amount, remaining)
            isPastDate = false
            let months = amount > 0 ? (remaining / amount).roundedUp(scale: 0) : .greatestFiniteMagnitude
            finishDate = remaining > 0 && months <= 1200
                ? calendar.date(byAdding: .month, value: NSDecimalNumber(decimal: months).intValue, to: today)
                : nil
        }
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

private extension Decimal {
    func roundedUp(scale: Int) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, .up)
        return result
    }
}
