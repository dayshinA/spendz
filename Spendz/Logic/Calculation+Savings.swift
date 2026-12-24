import Foundation

extension Calculation {
    static func ableToSave(monthlyIncome: Decimal, monthlyCost: Decimal, everydaySpending: Decimal?) -> Calculation {
        Calculation(
            title: "Able to save",
            summary: "Your regular income for a month, minus your payments and your everyday spending.",
            lines: [
                Line("Income", .money(monthlyIncome)),
                Line("Payments", .money(-monthlyCost)),
                Line("Everyday spending", .money(-(everydaySpending ?? 0))),
            ],
            results: [Line("Able to save each month", .money(monthlyIncome - monthlyCost - (everydaySpending ?? 0)))],
            notes: (everydaySpending == nil
                ? ["You haven't added your everyday spending yet, so the real figure is lower."] : [])
                + ["One-off money isn't counted."]
        )
    }

    /// What every goal still needs from the user each month, on top of the payments that already fund them.
    static func goalsNeed(
        _ ableToSave: AbleToSave, goals: [SavingsGoal], payments: [Payment], from now: Date,
        calendar: Calendar = .current
    ) -> Calculation {
        let counted = goals
            .map { (goal: $0, progress: SavingsProgress(goal: $0, from: now, calendar: calendar)) }
            .filter { !$0.progress.isPastDate && !$0.progress.isReached }
        var lines = counted.map { Line("\($0.goal.name)", .money($0.progress.monthlyNeeded)) }
        for payment in payments {
            let need = counted.filter { $0.goal.fundedBy?.id == payment.id }.reduce(0) { $0 + $1.progress.monthlyNeeded }
            let paidIn = PaymentTotals(payments: [payment], on: now, calendar: calendar).monthlyCost
            // A payment can only cover the goals it is linked to.
            let covered = min(need, paidIn)
            if covered > 0 {
                lines.append(Line("\(payment.name)", detail: "Already paid in", .money(-covered)))
            }
        }
        return Calculation(
            title: "What your goals need",
            summary: "What each goal needs a month, minus the payments that already go towards them. Spendz compares this with what you're able to save.",
            lines: lines,
            results: [
                Line("Your goals need", .money(ableToSave.goalsNeed)),
                Line("Able to save each month", .money(ableToSave.monthly)),
            ],
            notes: ["Goals you've reached, or that are past their date, need nothing."]
        )
    }

    /// Works out the side of a goal's plan that the user didn't choose.
    static func plan(_ progress: SavingsProgress, currency: Currency) -> Calculation {
        var lines = [Line("Target", .money(progress.target))]
        if progress.saved != 0 { lines.append(Line("Saved so far", .money(-progress.saved))) }
        var results = [Line("Still to save", .money(progress.remaining))]
        var notes: [LocalizedStringResource] = []
        if !progress.isPastDate {
            let remaining = progress.remaining
            switch progress.plan {
            case .by:
                if let months = progress.months {
                    results.append(Line(
                        "Each month",
                        detail: "\(remaining, format: .money(in: currency)) ÷ ^[\(months) month](inflect: true)",
                        .money(progress.monthlyNeeded)
                    ))
                }
                notes = [
                    "Part of a month counts as a whole one.",
                    "The amount is rounded up slightly, so you always reach the target.",
                ]
            case .monthly(let amount):
                if let months = progress.months {
                    results.append(Line(
                        "Time to save",
                        detail: "\(remaining, format: .money(in: currency)) ÷ \(amount, format: .money(in: currency)), rounded up",
                        .months(months)
                    ))
                }
                notes = ["The date is that many months from today."]
            }
        }
        return Calculation(
            title: "Your savings plan",
            summary: "Spendz takes what you've saved off the target. You chose a date or a monthly amount, and it works out the other.",
            lines: lines, results: results,
            notes: notes + ["Only money you log on the goal counts as saved. This is worked out again each time you log some."]
        )
    }

    static func savedEachMonth(_ months: [MonthlySavings.Month]) -> Calculation {
        Calculation(
            title: "Saved each month",
            summary: "The money you logged on all your goals in each month, minus any you took out.",
            lines: months.map { Line("\($0.start, format: .dateTime.month(.wide).year())", .money($0.saved)) },
            results: [Line("Six months together", .money(months.reduce(0) { $0 + $1.saved }))],
            notes: ["A month is negative when you took out more than you put in."]
        )
    }

    /// When each goal should be reached, going by the money logged.
    static func finishDates(
        of goals: [SavingsGoal], extraMonthly: Decimal, from now: Date, currency: Currency, calendar: Calendar = .current
    ) -> Calculation {
        let lines = goals.compactMap { goal -> Line? in
            let remaining = SavingsProgress(goal: goal, from: now, calendar: calendar).remaining
            let rate = SavingsInsight(goal: goal, extraMonthly: 0, from: now, calendar: calendar).monthlyRate
            guard let months = SavingsProgress.months(toSave: remaining, at: rate) else { return nil }
            return Line(
                "\(goal.name)",
                detail: "\(remaining, format: .money(in: currency)) to save ÷ \(rate, format: .money(in: currency)) a month",
                .months(months)
            )
        }
        var notes: [LocalizedStringResource] = [
            "Your monthly saving is the average of up to the last three full months. This month and the goal's first month aren't counted, as they may be part months.",
            "Until there is a full month to go by, Spendz uses the goal's plan.",
            "A goal is on track when you save at least what it needs each month. If you chose a date, a goal on track never shows a later one.",
        ]
        if extraMonthly > 0 {
            notes.append("To see how much sooner cancelling gets you there, Spendz adds \(extraMonthly, format: .money(in: currency)) a month from your flagged payments and works it out again.")
        }
        return Calculation(
            title: "When you'll reach your goals",
            summary: "What is still to save, divided by what you save each month, rounded up to whole months.",
            lines: lines, notes: notes
        )
    }
}
