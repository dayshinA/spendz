import Foundation
import Testing
@testable import Spendz

/// Each explanation has to add up to the figure the app shows.
@MainActor
struct CalculationTests {
    private let calendar = Calendar.london

    @Test func costExplainsTheYearThenTheMonth() throws {
        let payments = try [
            payment("Gym", 10, .weekly), payment("Music", 12, .monthly), payment("Video", 8, .monthly),
            payment("Water", 60, .quarterly), payment("Car", 480, .yearly),
        ]
        payments[2].cancelledAt = try calendar.day("2026-01-02")
        let today = try calendar.day("2026-01-14")
        let totals = PaymentTotals(payments: payments, on: today, calendar: calendar)
        let result = Calculation.cost(of: payments, on: today, currency: .pound, calendar: calendar)
        // 520 + 144 + 240 + 480. The cancelled one is left out.
        #expect(sum(result.lines) == 1384)
        #expect(result.results.map(\.value) == [.money(totals.yearlyCost), .money(totals.monthlyCost)])
    }

    @Test func leftEachMonthAddsUp() throws {
        let incomes = [
            Income(name: "Job", amount: 500, schedule: .weekly), Income(name: "Side", amount: 100),
            Income(name: "Gift", amount: 50, receivedOn: try calendar.day("2026-01-10")),
        ]
        let payments = try [payment("Rent", 600, .monthly), payment("Car", 480, .yearly)]
        let today = try calendar.day("2026-01-14")
        let result = Calculation.leftEachMonth(
            incomes: incomes, payments: payments, on: today, currency: .pound, calendar: calendar
        )
        let shown = WhatsLeft(
            monthlyIncome: try #require(IncomeTotals(incomes: incomes, on: today, calendar: calendar).monthly),
            totals: PaymentTotals(payments: payments, on: today, calendar: calendar)
        ).monthly
        #expect(result.lines.count == 3)
        #expect(addsUp(result))
        #expect(result.results.first?.value == .money(shown))
    }

    @Test func leftUntilPaydayListsWhatLeavesInThePayPeriod() throws {
        let job = Income(name: "Job", amount: 2000, paydayOfMonth: 28)
        let payments = try [payment("Gym", 10, .weekly), payment("Rent", 600, .monthly), payment("Car", 480, .yearly, on: "2026-03-01")]
        let result = try #require(Calculation.leftUntilPayday(
            income: job, payments: payments, from: try calendar.day("2026-01-14"), currency: .pound, calendar: calendar
        ))
        // The gym leaves on the 5th, 12th, 19th and 26th. The car isn't due before payday.
        #expect(result.lines.map(\.value) == [.money(2000), .money(-40), .money(-600)])
        #expect(result.results.first?.value == .money(1360))
        #expect(Calculation.leftUntilPayday(
            income: Income(amount: 10), payments: [], from: .now, currency: .pound, calendar: calendar
        ) == nil)
    }

    @Test func goalsNeedLeavesOutWhatIsAlreadyPaidIn() throws {
        let today = try calendar.day("2026-01-14")
        let order = try payment("Standing order", 100, .monthly)
        let goals = [
            SavingsGoal(name: "Car", target: 8000, plan: .monthly(150)),
            SavingsGoal(name: "Trip", target: 500, plan: .monthly(50)),
            SavingsGoal(name: "Late", target: 500, plan: .by(try calendar.day("2026-01-01"))),
        ]
        goals[0].fundedBy = order
        let able = try #require(AbleToSave(
            monthlyIncome: 1000, everydaySpending: 200, payments: [order], goals: goals, from: today, calendar: calendar
        ))
        let need = Calculation.goalsNeed(able, goals: goals, payments: [order], from: today, calendar: calendar)
        #expect(able.goalsNeed == 100)
        #expect(addsUp(need))
        #expect(need.lines.count == 3)

        let saving = Calculation.ableToSave(monthlyIncome: 1000, monthlyCost: 100, everydaySpending: 200)
        #expect(addsUp(saving))
        #expect(saving.results.first?.value == .money(able.monthly))
    }

    @Test func aPlanExplainsTheSideThatWasWorkedOut() throws {
        let today = try calendar.day("2026-01-14")
        let byDate = Calculation.plan(
            SavingsProgress(target: 1000, saved: 400, plan: .by(try calendar.day("2026-05-20")), from: today, calendar: calendar),
            currency: .pound
        )
        // Four whole months and a part one.
        #expect(addsUp(byDate))
        #expect(byDate.results.map(\.value) == [.money(600), .money(120)])

        let monthly = Calculation.plan(
            SavingsProgress(target: 1000, saved: 0, plan: .monthly(300), from: today, calendar: calendar), currency: .pound
        )
        #expect(monthly.results.map(\.value) == [.money(1000), .months(4)])

        let late = Calculation.plan(
            SavingsProgress(target: 10, saved: 0, plan: .by(try calendar.day("2026-01-01")), from: today, calendar: calendar),
            currency: .pound
        )
        #expect(late.results.map(\.value) == [.money(10)])
    }

    @Test func theLowestPointAddsUpWithRoundedSpending() throws {
        let incomes = [
            Income(name: "Job", amount: 2000, paydayOfMonth: 28, isMainPay: true),
            Income(name: "Side", amount: 20, schedule: .weekly, knownPayday: try calendar.day("2026-01-16")),
        ]
        let forecast = try #require(PaydayForecast(
            balance: 500, incomes: incomes, payments: [try payment("Gym", 10, .weekly), try payment("Rent", 300, .monthly)],
            everydaySpending: 200, from: try calendar.day("2026-01-01"), calendar: calendar
        ))
        let result = Calculation.lowestPoint(forecast, currency: .pound)
        #expect(addsUp(result))
        #expect(result.results.first?.value == .money(forecast.lowest.balance))
        // 200 a month over the 31 days between paydays.
        let days = forecast.days.count { $0.date <= forecast.lowest.date }
        guard case .money(let spending)? = result.lines.last?.value else {
            Issue.record("No spending line")
            return
        }
        #expect(abs(spending + 200 * Decimal(days) / 31) < Decimal(string: "0.01")!)
    }

    @Test func theEstimatedBalanceAddsUp() throws {
        let account = Account(name: "Barclays")
        account.setBalance(500, on: try calendar.day("2026-01-04"), isAfterPayments: false)
        let estimate = try #require(BalanceEstimate(
            account: account, payments: [try payment("Gym", 10, .weekly), try payment("Rent", 300, .monthly)],
            incomes: [Income(name: "Side", amount: 20, schedule: .weekly, knownPayday: try calendar.day("2026-01-09"))],
            monthlySpending: 200, on: try calendar.day("2026-01-20"), calendar: calendar
        ))
        let result = Calculation.balance(estimate, currency: .pound)
        // The last balance, the income, two payments and everyday spending.
        #expect(result.lines.count == 5)
        #expect(addsUp(result))
        #expect(result.results.first?.value == .money(estimate.amount))
    }

    @Test func safeToSpendAndAShortfallAddUp() throws {
        let today = try calendar.day("2026-01-14")
        let account = Account(name: "Barclays")
        account.setBalance(100, on: today, isAfterPayments: false)
        let incomes = [Income(name: "Job", amount: 2000, paydayOfMonth: 28)]
        let payments = try [payment("Gym", 10, .weekly), payment("Rent", 300, .monthly, on: "2026-01-20")]
        let balances = AccountBalances(
            accounts: [account], incomes: incomes, payments: payments, everydaySpending: 200, spendingFrom: nil,
            on: today, calendar: calendar
        )
        let safe = try #require(SafeToSpend(
            balances: balances, incomes: incomes, payments: payments, from: today, calendar: calendar
        ))
        let result = Calculation.safeToSpend(safe, currency: .pound)
        #expect(result.lines.map(\.value) == [.money(100), .money(-20), .money(-300)])
        #expect(addsUp(result))

        let shortfall = try #require(
            balances.shortfalls(until: incomes.mainPay, from: today, calendar: calendar).first
        )
        let short = Calculation.shortfall(shortfall, currency: .pound)
        #expect(addsUp(short))
        #expect(short.results.first?.value == .money(-shortfall.amount))
    }

    @Test func cancelledAndUpcomingCountEachDate() throws {
        let today = try calendar.day("2026-01-14")
        let gym = try payment("Gym", 10, .weekly)
        let upcoming = UpcomingPayments(payments: [gym], in: .month, from: today, calendar: calendar)
        let left = Calculation.upcoming(upcoming, currency: .pound)
        #expect(left.lines.count == 1)
        #expect(addsUp(left))
        #expect(sum(left.lines) == 20)

        gym.cancelledAt = try calendar.day("2026-01-05")
        let saved = Calculation.cancelled([gym], on: today, currency: .pound, calendar: calendar)
        #expect(addsUp(saved))
        #expect(sum(saved.lines) == 10)
    }

    @Test func insightsAddUp() throws {
        let today = try calendar.day("2026-01-14")
        let payments = try [payment("Gym", 10, .weekly), payment("Rent", 600, .monthly), payment("Car", 480, .yearly)]
        payments[1].changePrice(to: 650, frequency: .monthly, on: today)
        payments[1].ownShare = 325
        let incomes = [
            Income(name: "Job", amount: 500, schedule: .fortnightly),
            Income(name: "Gift", amount: 50, tag: .gift, receivedOn: today),
        ]
        let totals = PaymentTotals(payments: payments, on: today, calendar: calendar)
        let breakdown = IncomeBreakdown(incomes: incomes, payments: totals, on: today, calendar: calendar)
        let year = YearAhead(payments: payments, incomes: incomes, from: today, calendar: calendar)
        #expect(addsUp(.incomeThisMonth(
            incomes: incomes, breakdown: breakdown, on: today, currency: .pound, calendar: calendar
        )))
        #expect(addsUp(.averageMonth(year, currency: .pound)))
        #expect(addsUp(.setAside(year)))
        #expect(addsUp(.rises(PriceRises(payments: payments, on: today, calendar: calendar), currency: .pound)))
        let split = Calculation.split(SpendingSplit(payments: payments, on: today, calendar: calendar).items)
        #expect(addsUp(split))
        // Each group is divided by 12 on its own, so the last digits can differ.
        #expect(abs(sum(split.lines) - totals.monthlyCost) < Decimal(string: "0.0001")!)
    }

    @Test func theCalculatorsAnswersAddUp() throws {
        let job = Income(name: "Job", amount: 500, schedule: .weekly, knownPayday: try calendar.day("2026-01-09"))
        let calculator = Calculator(
            incomes: [job, Income(name: "Side", amount: 100)], payments: [try payment("Rent", 600, .monthly)],
            goals: [SavingsGoal(name: "Car", target: 8000, plan: .monthly(800))], everydaySpending: 520,
            today: try calendar.day("2026-01-14"), calendar: calendar
        )
        job.isMainPay = true
        let now = try #require(calculator.now)
        let added = try #require(calculator.adding(30, .weekly))
        #expect(addsUp(.newPayment(30, .weekly, now: now, after: added, currency: .pound)))
        let paid = try #require(calculator.changing(job, to: 400))
        #expect(addsUp(.newPay(400, for: job, calculator: calculator, after: paid, currency: .pound)))
        #expect(addsUp(try #require(.beforePayday(calculator.buying(100)))))
        #expect(addsUp(.newGoal(needs: 50, now: now.ableToSave)))
    }

    private func addsUp(_ calculation: Calculation) -> Bool {
        guard case .money(let result)? = calculation.results.first?.value else { return false }
        // Dividing by 12 can leave a difference far below a penny.
        return abs(sum(calculation.lines) - result) < Decimal(string: "0.0001")!
    }

    private func sum(_ lines: [Calculation.Line]) -> Decimal {
        lines.reduce(0) { total, line in
            if case .money(let amount) = line.value { total + amount } else { total }
        }
    }

    private func payment(
        _ name: String, _ amount: Decimal, _ frequency: PaymentFrequency, on date: String = "2026-01-05"
    ) throws -> Payment {
        Payment(
            name: name, amount: amount, frequency: frequency, paymentDate: try calendar.day(date),
            type: .bill, category: .other
        )
    }
}
