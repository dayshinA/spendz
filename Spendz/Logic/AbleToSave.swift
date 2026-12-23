import Foundation

/// What a month's income leaves for saving, compared with what the goals still need from it.
struct AbleToSave {
    /// After payments and everyday spending. Negative when they are higher than the income.
    let monthly: Decimal
    /// What the goals need on top of the payments that already fund them.
    let goalsNeed: Decimal
    /// What payments linked to goals already put aside. `monthly` has these taken off.
    let alreadyFunded: Decimal
    /// How much more the goals need than there is to save. Zero when they fit.
    let shortfall: Decimal
    /// Goals past their date have no monthly amount, so they aren't counted.
    let hasPastDateGoals: Bool

    /// Nil without a regular income, as there is nothing to compare the goals with.
    init?(
        monthlyIncome: Decimal?,
        everydaySpending: Decimal?,
        payments: [Payment],
        goals: [SavingsGoal],
        from now: Date,
        calendar: Calendar = .current
    ) {
        guard let monthlyIncome else { return nil }
        let totals = PaymentTotals(payments: payments, on: now, calendar: calendar)
        let left = WhatsLeft(monthlyIncome: monthlyIncome, totals: totals)
        monthly = left.monthly - (everydaySpending ?? 0)

        let planned = goals.map { (goal: $0, progress: SavingsProgress(goal: $0, from: now, calendar: calendar)) }
        let counted = planned.filter { !$0.progress.isPastDate }
        hasPastDateGoals = counted.count < planned.count

        // Grouped by payment, so one that funds several goals is only counted once.
        var need = Decimal.zero
        var funded = Decimal.zero
        for (_, group) in Dictionary(grouping: counted, by: { $0.goal.fundedBy?.id }) {
            let groupNeed = group.reduce(0) { $0 + $1.progress.monthlyNeeded }
            let payment = group.first?.goal.fundedBy
            let paidIn = payment.map { PaymentTotals(payments: [$0], on: now, calendar: calendar).monthlyCost } ?? 0
            need += max(groupNeed - paidIn, 0)
            funded += paidIn
        }
        goalsNeed = need.rounded(scale: 2, .plain)
        alreadyFunded = funded
        shortfall = goalsNeed > 0 ? max(goalsNeed - monthly, 0).rounded(scale: 2, .plain) : 0
    }
}
