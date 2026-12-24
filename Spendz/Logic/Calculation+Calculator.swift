import Foundation

extension Calculation {
    /// A month with one more regular payment.
    static func newPayment(
        _ price: Decimal, _ frequency: PaymentFrequency, now: MonthOutlook, after: MonthOutlook, currency: Currency
    ) -> Calculation {
        Calculation(
            title: "With this payment",
            summary: "Spendz turns the price into a monthly amount and takes it off what you have left each month now.",
            lines: [
                Line("Left each month now", .money(now.whatsLeft.monthly)),
                Line(
                    "New payment",
                    detail: "\(price, format: .money(in: currency)) × \(frequency.paymentsPerYear.formatted()) ÷ 12",
                    .money(-PaymentTotals(amount: price, frequency: frequency).monthlyCost)
                ),
            ],
            results: outlookResults(after)
        )
    }

    /// A month with a different amount for one income.
    static func newPay(
        _ amount: Decimal, for income: Income, calculator: Calculator, after: MonthOutlook, currency: Currency
    ) -> Calculation {
        let newMonthly = income.schedule.monthlyEquivalent(of: amount)
        let others = calculator.incomes.filter { $0.isRegular && $0.id != income.id }
        let otherIncome = others.reduce(0) { $0 + $1.monthlyAmount }
        let costs = PaymentTotals(
            payments: calculator.payments, on: calculator.today, calendar: calculator.calendar
        ).monthlyCost
        var lines = [Line(
            "New pay",
            detail: income.schedule == .monthly ? nil
                : "\(amount, format: .money(in: currency)) × \(income.schedule.paydaysPerYear.formatted()) ÷ 12",
            .money(newMonthly)
        )]
        if otherIncome > 0 { lines.append(Line("Your other regular income", .money(otherIncome))) }
        lines.append(Line("Your payments", .money(-costs)))
        return Calculation(
            title: "On the new pay",
            summary: "Spendz works out a month with the new amount, and takes off your payments.",
            lines: lines,
            results: outlookResults(after) + [Line(
                "Income used by payments", detail: "Payments ÷ income, up to 100%", .share(after.whatsLeft.committedShare)
            )]
        )
    }

    private static func outlookResults(_ after: MonthOutlook) -> [Line] {
        [
            Line("Left each month", .money(after.whatsLeft.monthly)),
            Line("Able to save each month", detail: "After everyday spending too", .money(after.ableToSave.monthly)),
        ]
    }

    /// What a one-off price is compared with. Nil without a payday.
    static func beforePayday(_ result: OneOffPrice) -> Calculation? {
        guard let left = result.leftUntilPayday else { return nil }
        return Calculation(
            title: "Before payday",
            summary: "Spendz takes the everyday spending for one pay off what's left until payday, then compares the price with the rest.",
            lines: [
                Line("Left until payday", detail: "The same as on Home", .money(left + result.everydaySpending)),
                Line("Everyday spending", detail: "For one pay", .money(-result.everydaySpending)),
            ],
            results: [
                Line("Left after everyday spending", .money(left)),
                Line("The price", .money(result.price)),
            ],
            notes: ["If you're paid weekly, only a week's part of your monthly everyday spending is taken off."]
        )
    }

    static func timeToSave(_ price: Decimal, ableToSave: Decimal, months: Int) -> Calculation {
        Calculation(
            title: "Time to save for it",
            summary: "The price divided by what you're able to save each month, rounded up to whole months.",
            lines: [
                Line("The price", .money(price)),
                Line("Able to save each month", .money(ableToSave)),
            ],
            results: [Line("Time to save", .months(months))],
            notes: ["This is if all of it goes towards the price, with nothing for your savings goals."]
        )
    }

    /// Whether a new goal fits beside the others.
    static func newGoal(needs monthlyNeeded: Decimal, now: AbleToSave) -> Calculation {
        Calculation(
            title: "Does it fit?",
            summary: "Spendz takes what your goals need, including this one, off what you're able to save each month.",
            lines: [
                Line("Able to save each month", .money(now.monthly)),
                Line("Your other goals need", .money(-now.goalsNeed)),
                Line("This goal needs", .money(-monthlyNeeded)),
            ],
            results: [Line("Left over", .money(now.monthly - now.goalsNeed - monthlyNeeded))],
            notes: ["Below zero means you'd be short by that much each month."]
        )
    }
}
