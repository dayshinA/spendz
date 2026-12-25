import Foundation

/// Tries out a price, a savings target or a different pay against the user's own money. Never changes what is saved.
struct Calculator {
    let incomes: [Income]
    let payments: [Payment]
    let goals: [SavingsGoal]
    let everydaySpending: Decimal?
    let today: Date
    var calendar = Calendar.current

    /// How a month looks today. Nil without a regular income.
    var now: MonthOutlook? { outlook(monthlyIncome: monthlyIncome) }

    /// How a month would look with one more regular payment.
    func adding(_ price: Decimal, _ frequency: PaymentFrequency) -> MonthOutlook? {
        outlook(
            monthlyIncome: monthlyIncome,
            extraCost: PaymentTotals(amount: price, frequency: frequency).monthlyCost
        )
    }

    /// How a month would look if one regular income paid a different amount each time.
    func changing(_ income: Income, to amount: Decimal) -> MonthOutlook? {
        outlook(monthlyIncome: monthlyIncome.map {
            $0 - income.monthlyAmount + income.schedule.monthlyEquivalent(of: amount)
        })
    }

    func buying(_ price: Decimal) -> OneOffPrice {
        let mainPay = incomes.mainPay
        let left = mainPay.flatMap {
            LeftUntilPayday(income: $0, payments: payments, from: today, calendar: calendar)
        }
        let spending = mainPay?.schedule.perPay(ofMonthly: everydaySpending ?? 0) ?? 0
        return OneOffPrice(
            price: price,
            leftUntilPayday: left.map { $0.amount - spending },
            everydaySpending: spending,
            nextPayday: left?.nextPayday,
            monthsToSave: now.flatMap { SavingsProgress.months(toSave: price, at: $0.ableToSave.monthly) }
        )
    }

    /// What a new goal would need, and how far short the user would be with their other goals. Zero when it all fits.
    func saving(_ target: Decimal, plan: SavingsPlan) -> (progress: SavingsProgress, shortfall: Decimal?) {
        let progress = SavingsProgress(target: target, saved: 0, plan: plan, from: today, calendar: calendar)
        let shortfall = now.map {
            max(progress.monthlyNeeded + $0.ableToSave.goalsNeed - $0.ableToSave.monthly, 0).rounded(scale: 2, .plain)
        }
        return (progress, shortfall)
    }

    private var monthlyIncome: Decimal? {
        IncomeTotals(incomes: incomes, on: today, calendar: calendar).monthly
    }

    private func outlook(monthlyIncome: Decimal?, extraCost: Decimal = 0) -> MonthOutlook? {
        // A price being tried out isn't a saved payment, so it comes off along with everyday spending.
        guard let monthlyIncome, let ableToSave = AbleToSave(
            monthlyIncome: monthlyIncome, everydaySpending: (everydaySpending ?? 0) + extraCost,
            payments: payments, goals: goals, from: today, calendar: calendar
        ) else { return nil }
        let cost = PaymentTotals(payments: payments, on: today, calendar: calendar).monthlyCost + extraCost
        return MonthOutlook(
            whatsLeft: WhatsLeft(monthlyIncome: monthlyIncome, monthlyCost: cost), ableToSave: ableToSave
        )
    }
}

/// What a month leaves, and whether that covers the savings goals.
struct MonthOutlook {
    let whatsLeft: WhatsLeft
    let ableToSave: AbleToSave
}

/// A single price set against what's left until payday.
struct OneOffPrice {
    let price: Decimal
    /// After payments and everyday spending. Nil until the main pay has a payday.
    let leftUntilPayday: Decimal?
    /// The part of a month's everyday spending that falls in one pay period.
    let everydaySpending: Decimal
    let nextPayday: Date?
    /// How long it takes when everything the user can save goes towards it. Nil when they can't save.
    let monthsToSave: Int?

    /// Nil when there is nothing to compare the price with.
    var fits: Bool? { leftUntilPayday.map { price <= $0 } }
}
