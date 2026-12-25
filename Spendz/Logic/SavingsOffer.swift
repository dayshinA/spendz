import Foundation

/// One-off money that has arrived, and the goals the user could put some of it towards.
struct SavingsOffer: Identifiable {
    let income: Income
    /// The goals not yet reached.
    let goals: [SavingsGoal]

    var id: UUID { income.id }

    /// The newest one-off money from the last month that hasn't been answered yet.
    /// Nil when there is none, or no goal to put it towards.
    init?(incomes: [Income], goals: [SavingsGoal], on now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        guard let oldest = calendar.date(byAdding: .month, value: -1, to: today) else { return nil }
        let waiting = incomes.compactMap { income -> (income: Income, day: Date)? in
            guard !income.hasAnsweredSavingsOffer, let receivedOn = income.receivedOn else { return nil }
            let day = calendar.startOfDay(for: receivedOn)
            return (oldest...today).contains(day) ? (income, day) : nil
        }
        let open = goals.filter { $0.saved < $0.target }
        guard let newest = waiting.max(by: { $0.day < $1.day }), !open.isEmpty else { return nil }
        income = newest.income
        self.goals = open
    }

    /// Logs the money on the goal, like any other money put in.
    func accept(_ amount: Decimal, towards goal: SavingsGoal, on date: Date = .now) {
        goal.log(amount, on: date)
        decline()
    }

    /// Stops asking about this money.
    func decline() {
        income.hasAnsweredSavingsOffer = true
        income.updatedAt = .now
    }
}
