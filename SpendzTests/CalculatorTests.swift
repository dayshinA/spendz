import Foundation
import SwiftData
import Testing
@testable import Spendz

@MainActor
struct CalculatorTests {
    private let calendar = Calendar.london

    @Test func aRegularPriceComesOffTheMonth() throws {
        let calculator = try calculator()
        let now = try #require(calculator.now)
        #expect(now.whatsLeft.monthly == 1500)
        #expect(now.ableToSave.monthly == 900)
        #expect(now.ableToSave.shortfall == 0)

        // 30 a week is 130 a month.
        let after = try #require(calculator.adding(30, .weekly))
        #expect(after.whatsLeft.monthly == 1370)
        #expect(after.ableToSave.monthly == 770)
        #expect(after.ableToSave.shortfall == 30)
    }

    @Test(arguments: [(Decimal(900), true), (Decimal(string: "900.01")!, false)])
    func aOneOffPriceIsComparedWithWhatIsLeftUntilPayday(price: Decimal, fits: Bool) throws {
        let result = try calculator().buying(price)
        #expect(result.leftUntilPayday == 900)
        #expect(result.nextPayday.map(calendar.text) == "2026-01-28")
        #expect(result.fits == fits)
    }

    @Test(arguments: [(Decimal(900), 1), (901, 2), (2700, 3)])
    func worksOutHowLongAPriceTakesToSaveFor(price: Decimal, months: Int) throws {
        #expect(try calculator().buying(price).monthsToSave == months)
    }

    @Test func everydaySpendingUntilPaydayFollowsThePaySchedule() throws {
        let job = Income(amount: 500, schedule: .weekly, knownPayday: try calendar.day("2026-01-09"))
        // 520 a month is 120 a week.
        let calculator = Calculator(
            incomes: [job], payments: [], goals: [], everydaySpending: 520,
            today: try calendar.day("2026-01-14"), calendar: calendar
        )
        #expect(calculator.buying(1).leftUntilPayday == 380)
    }

    @Test func withoutAPaydayThereIsOnlyTheTimeToSave() throws {
        let calculator = Calculator(
            incomes: [Income(amount: 1000)], payments: [], goals: [], everydaySpending: nil,
            today: try calendar.day("2026-01-14"), calendar: calendar
        )
        #expect(calculator.buying(1500).fits == nil)
        #expect(calculator.buying(1500).monthsToSave == 2)
    }

    @Test func aDateGivesTheMonthlyAmount() throws {
        let calculator = try calculator()
        let plan = SavingsPlan.by(try calendar.day("2026-05-14"))
        // The other goal already needs 800 of the 900.
        let result = calculator.saving(600, plan: plan)
        #expect(result.progress.monthlyNeeded == 150)
        #expect(result.shortfall == 50)
        #expect(calculator.saving(400, plan: plan).shortfall == 0)
    }

    @Test func aMonthlyAmountGivesTheDate() throws {
        let result = try calculator().saving(600, plan: .monthly(100))
        #expect(result.progress.finishDate.map(calendar.text) == "2026-07-14")
        #expect(result.shortfall == 0)
    }

    @Test func aPayCutChangesTheShareAndWhatIsLeft() throws {
        let calculator = try calculator()
        let job = try #require(calculator.incomes.first)
        let now = try #require(calculator.now)
        let after = try #require(calculator.changing(job, to: 1000))
        #expect(now.whatsLeft.committedShare == 0.25)
        #expect(after.whatsLeft.committedShare == 0.5)
        #expect(after.whatsLeft.monthly == 500)
        #expect(after.ableToSave.monthly == -100)
        #expect(after.ableToSave.shortfall == 900)
        #expect(calculator.buying(100).fits == true)
    }

    @Test func changingOneIncomeKeepsTheOthers() throws {
        let job = Income(name: "Job", amount: 2000)
        let side = Income(name: "Side", amount: 30, schedule: .weekly)
        let calculator = Calculator(
            incomes: [job, side], payments: [], goals: [], everydaySpending: nil,
            today: try calendar.day("2026-01-14"), calendar: calendar
        )
        // 60 a week is 260 a month.
        #expect(calculator.changing(side, to: 60)?.whatsLeft.monthly == 2260)
    }

    @Test func withoutAnIncomeOnlyThePlanIsWorkedOut() throws {
        let gift = Income(amount: 50, receivedOn: try calendar.day("2026-01-12"))
        let calculator = Calculator(
            incomes: [gift], payments: [], goals: [], everydaySpending: 600,
            today: try calendar.day("2026-01-14"), calendar: calendar
        )
        #expect(calculator.now == nil)
        #expect(calculator.adding(45, .monthly) == nil)
        #expect(calculator.buying(400).fits == nil)
        #expect(calculator.buying(400).monthsToSave == nil)
        let result = calculator.saving(600, plan: .monthly(100))
        #expect(result.progress.finishDate != nil)
        #expect(result.shortfall == nil)
    }

    @Test func tryingNumbersChangesNothingSaved() throws {
        let container = try ModelContainer(
            for: Schema(SpendzStore.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let calculator = try calculator()
        for income in calculator.incomes { context.insert(income) }
        for payment in calculator.payments { context.insert(payment) }
        for goal in calculator.goals { context.insert(goal) }
        try context.save()

        _ = calculator.adding(45, .monthly)
        _ = calculator.buying(400)
        _ = calculator.saving(600, plan: .monthly(100))
        _ = calculator.changing(calculator.incomes[0], to: 1000)
        #expect(!context.hasChanges)
        #expect(try context.fetchCount(FetchDescriptor<Payment>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<SavingsGoal>()) == 1)
        #expect(calculator.incomes[0].amount == 2000)
    }

    /// 14 January 2026: 2,000 paid on the 28th, 500 of payments, 600 of everyday spending and a goal needing 800.
    private func calculator() throws -> Calculator {
        let rent = Payment(
            name: "Rent", amount: 500, frequency: .monthly, paymentDate: try calendar.day("2026-01-20"),
            type: .standingOrder, category: .housing
        )
        return Calculator(
            incomes: [Income(amount: 2000, paydayOfMonth: 28)],
            payments: [rent],
            goals: [SavingsGoal(name: "Car", target: 8000, plan: .monthly(800))],
            everydaySpending: 600,
            today: try calendar.day("2026-01-14"),
            calendar: calendar
        )
    }
}
