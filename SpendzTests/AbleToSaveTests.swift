import Foundation
import SwiftData
import Testing
@testable import Spendz

@MainActor
struct AbleToSaveTests {
    private let calendar = Calendar.london
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: Schema(SpendzStore.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test func isNilWithoutAnIncome() throws {
        #expect(try ableToSave(monthlyIncome: nil, goals: [goal(.monthly(100))]) == nil)
    }

    @Test(arguments: [(nil, 1500), (600, 900), (1600, -100)] as [(Decimal?, Decimal)])
    func takesPaymentsAndEverydaySpendingOffIncome(spending: Decimal?, expected: Decimal) throws {
        let result = try #require(try ableToSave(spending: spending, payments: [payment(500)]))
        #expect(result.monthly == expected)
        #expect(result.goalsNeed == 0)
        #expect(result.shortfall == 0)
    }

    @Test func countsTheMonthlyEquivalentOfWeeklyPay() throws {
        // 300 a week is 1,300 a month.
        let income = Income(amount: 300, schedule: .weekly).monthlyAmount
        #expect(try ableToSave(monthlyIncome: income, payments: [payment(500)], goals: [])?.monthly == 800)
    }

    @Test(arguments: [(Decimal(1700), Decimal(0)), (1800, 100), (2100, 400)])
    func comparesWhatEveryGoalNeedsWithWhatIsAvailable(spending: Decimal, shortfall: Decimal) throws {
        let goals = [goal(.monthly(100)), goal(.by(try calendar.day("2026-04-14")))]
        let result = try #require(try ableToSave(spending: spending, goals: goals))
        #expect(result.goalsNeed == 300)
        #expect(result.shortfall == shortfall)
    }

    @Test func aLinkedPaymentIsNotCountedTwice() throws {
        let standingOrder = payment(100)
        let goal = goal(.monthly(100))
        let unlinked = try #require(try ableToSave(spending: 1900, payments: [standingOrder], goals: [goal]))
        #expect(unlinked.monthly == 0)
        #expect(unlinked.shortfall == 100)

        goal.fundedBy = standingOrder
        let linked = try #require(try ableToSave(spending: 1900, payments: [standingOrder], goals: [goal]))
        #expect(linked.monthly == 0)
        #expect(linked.goalsNeed == 0)
        #expect(linked.alreadyFunded == 100)
        #expect(linked.shortfall == 0)
    }

    @Test func aPaymentFundingTwoGoalsIsCountedOnce() throws {
        // 1,200 a year is 100 a month.
        let standingOrder = payment(1200, .yearly)
        let goals = [goal(.monthly(80)), goal(.monthly(70))]
        for goal in goals { goal.fundedBy = standingOrder }
        let result = try #require(try ableToSave(payments: [standingOrder], goals: goals))
        #expect(result.goalsNeed == 50)
        #expect(result.alreadyFunded == 100)
    }

    @Test func extraMoneyInOneGoalDoesntCoverAnother() throws {
        let standingOrder = payment(300)
        let funded = goal(.monthly(100))
        funded.fundedBy = standingOrder
        let result = try #require(try ableToSave(payments: [standingOrder], goals: [funded, goal(.monthly(50))]))
        #expect(result.goalsNeed == 50)
    }

    @Test func leavesOutGoalsThatAreReachedOrPastTheirDate() throws {
        let reached = goal(.monthly(100))
        reached.log(600)
        let past = goal(.by(try calendar.day("2026-01-13")))
        let result = try #require(try ableToSave(goals: [reached, past]))
        #expect(result.goalsNeed == 0)
        #expect(result.hasPastDateGoals)
        #expect(try ableToSave(goals: [reached])?.hasPastDateGoals == false)
    }

    @Test func deletingALinkedPaymentKeepsTheGoal() throws {
        let standingOrder = payment(100)
        goal(.monthly(100)).fundedBy = standingOrder
        try context.save()
        #expect(standingOrder.fundedGoals.count == 1)

        try context.deleteAndSave([standingOrder])
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<SavingsGoal>()).first)
        #expect(saved.fundedBy == nil)
    }

    /// Checks an income of 2,000 on 14 January 2026.
    private func ableToSave(
        spending: Decimal? = nil, payments: [Payment] = [], goals: [SavingsGoal] = []
    ) throws -> AbleToSave? {
        try ableToSave(monthlyIncome: 2000, spending: spending, payments: payments, goals: goals)
    }

    private func ableToSave(
        monthlyIncome: Decimal?, spending: Decimal? = nil, payments: [Payment] = [], goals: [SavingsGoal]
    ) throws -> AbleToSave? {
        AbleToSave(
            monthlyIncome: monthlyIncome, everydaySpending: spending, payments: payments, goals: goals,
            from: try calendar.day("2026-01-14"), calendar: calendar
        )
    }

    private func payment(_ amount: Decimal, _ frequency: PaymentFrequency = .monthly) -> Payment {
        let payment = Payment(
            name: "Savings", amount: amount, frequency: frequency, paymentDate: .now,
            type: .standingOrder, category: .other
        )
        context.insert(payment)
        return payment
    }

    /// A goal with a target of 600.
    @discardableResult
    private func goal(_ plan: SavingsPlan) -> SavingsGoal {
        let goal = SavingsGoal(name: "Holiday", target: 600, plan: plan)
        context.insert(goal)
        return goal
    }
}
