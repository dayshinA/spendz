import Foundation

/// Whether a goal is being saved for fast enough, going by the money logged, and when it will be reached.
struct SavingsInsight {
    enum Status {
        case onTrack, behind, reached, pastDate
        /// There is no full month of saving to judge yet.
        case tooSoon
    }

    let status: Status
    /// The average of up to three full months. Nil until there is one.
    let monthlyPace: Decimal?
    /// What the finish date counts on being saved each month: the pace, or the plan until there is one.
    let monthlyRate: Decimal
    /// At the current pace, or from the plan until there is one. Nil when it would never be reached.
    let expectedFinish: Date?
    /// When it would be reached if the money from the flagged payments went to this goal too.
    let finishAfterCancelling: Date?
    /// Whole months gained by cancelling. Nil when there is no finish date to compare with.
    let monthsSooner: Int?

    /// `extraMonthly` is what cancelling the flagged payments would free up.
    init(goal: SavingsGoal, extraMonthly: Decimal, from now: Date, calendar: Calendar = .current) {
        let progress = SavingsProgress(goal: goal, from: now, calendar: calendar)
        let pace = Self.pace(of: goal, from: now, calendar: calendar)
        monthlyPace = pace

        if progress.isReached {
            status = .reached
        } else if progress.isPastDate {
            status = .pastDate
        } else if let pace {
            // Rounded up like the monthly amount, so a goal isn't behind by part of a penny.
            status = pace.rounded(scale: 2, .up) >= progress.monthlyNeeded ? .onTrack : .behind
        } else {
            status = .tooSoon
        }

        // A goal past its date has no monthly amount to fall back on.
        let rate = pace ?? (progress.isPastDate ? 0 : progress.monthlyNeeded)
        monthlyRate = rate
        let today = calendar.startOfDay(for: now)
        let months = SavingsProgress.months(toSave: progress.remaining, at: rate)
        let finish = months.flatMap { calendar.date(byAdding: .month, value: $0, to: today) }
        if status == .tooSoon {
            expectedFinish = progress.finishDate
        } else if status == .onTrack, case .by = goal.plan, let finish, let planned = progress.finishDate {
            // Counting whole months from today can land a few days after the chosen date.
            expectedFinish = min(finish, planned)
        } else {
            expectedFinish = finish
        }

        let fewerMonths = extraMonthly > 0
            ? SavingsProgress.months(toSave: progress.remaining, at: rate + extraMonthly)
            : nil
        finishAfterCancelling = fewerMonths.flatMap { calendar.date(byAdding: .month, value: $0, to: today) }
        if let months, let fewerMonths {
            monthsSooner = months - fewerMonths
        } else {
            monthsSooner = nil
        }
    }

    /// Skips the month of the first entry, which is often a part month or money saved before using Spendz.
    private static func pace(of goal: SavingsGoal, from now: Date, calendar: Calendar) -> Decimal? {
        guard let first = goal.entries.map(\.date).min() else { return nil }
        let firstMonth = calendar.startOfMonth(for: first)
        let fullMonths = MonthlySavings(entries: goal.entries, monthCount: 4, from: now, calendar: calendar)
            .months.dropLast().filter { $0.start > firstMonth }
        guard !fullMonths.isEmpty else { return nil }
        return fullMonths.reduce(0) { $0 + $1.saved } / Decimal(fullMonths.count)
    }
}
