import Foundation
import Testing
@testable import Spendz

@MainActor
struct SavingsProgressTests {
    private let calendar = Calendar.london

    @Test(arguments: [
        ("2026-07-14", Decimal(100)),
        // A part month counts as a month to save in.
        ("2026-07-15", 85.72),
        ("2026-01-20", 600),
        ("2026-01-14", 600),
    ])
    func worksOutTheMonthlyAmountFromADate(date: String, expected: Decimal) throws {
        let progress = try progress(saved: 0, .by(calendar.day(date)))
        #expect(progress.monthlyNeeded == expected)
        #expect(try progress.finishDate == calendar.day(date))
        #expect(!progress.isPastDate)
    }

    @Test(arguments: [(Decimal(100), "2026-07-14"), (250, "2026-04-14"), (600, "2026-02-14"), (1000, "2026-02-14")])
    func worksOutTheDateFromAMonthlyAmount(amount: Decimal, expected: String) throws {
        let finishDate = try #require(try progress(saved: 0, .monthly(amount)).finishDate)
        #expect(calendar.text(finishDate) == expected)
    }

    @Test func loggingMoneyLowersWhatADateGoalNeeds() throws {
        let goal = SavingsGoal(name: "Holiday", target: 600, plan: .by(try calendar.day("2026-07-14")))
        goal.log(200)
        goal.log(-50)
        let progress = SavingsProgress(goal: goal, from: try calendar.day("2026-01-14"), calendar: calendar)
        #expect(goal.saved == 150)
        #expect(progress.share == 0.25)
        #expect(progress.remaining == 450)
        #expect(progress.monthlyNeeded == 75)
    }

    @Test func loggingMoneyBringsAMonthlyGoalForward() throws {
        let progress = try progress(saved: 550, .monthly(100))
        #expect(progress.monthlyNeeded == 50)
        #expect(try progress.finishDate == calendar.day("2026-02-14"))
    }

    @Test(arguments: [Decimal(600), 700])
    func needsNothingOnceReached(saved: Decimal) throws {
        for plan in [SavingsPlan.by(try calendar.day("2025-12-01")), .monthly(100)] {
            let progress = try progress(saved: saved, plan)
            #expect(progress.isReached)
            #expect(progress.share == 1)
            #expect(progress.monthlyNeeded == 0)
            #expect(progress.finishDate == nil)
            #expect(!progress.isPastDate)
        }
    }

    @Test func needsAllThatRemainsWhenTheDateHasPassed() throws {
        let progress = try progress(saved: 100, .by(calendar.day("2026-01-13")))
        #expect(progress.isPastDate)
        #expect(progress.monthlyNeeded == 500)
    }

    @Test func hasNoFinishDateWhenItIsTooFarAway() throws {
        #expect(try progress(saved: 0, .monthly(0.01)).finishDate == nil)
    }

    @Test func savingFromTheEndOfALongMonthCountsWholeMonths() throws {
        let progress = SavingsProgress(
            target: 600, saved: 0, plan: .by(try calendar.day("2026-02-28")),
            from: try calendar.day("2026-01-31"), calendar: calendar
        )
        #expect(progress.monthlyNeeded == 600)
    }

    @Test func changingThePlanReplacesTheOldOne() throws {
        let goal = SavingsGoal(name: "Holiday", target: 600, plan: .monthly(100))
        let date = try calendar.day("2026-07-14")
        goal.plan = .by(date)
        #expect(goal.plan == .by(date))
        #expect(goal.monthlyAmount == nil)
        goal.plan = .monthly(50)
        #expect(goal.plan == .monthly(50))
        #expect(goal.targetDate == nil)
    }

    @Test func totalsDontLetOneGoalFillAnother() {
        let full = SavingsGoal(name: "Phone", target: 100, plan: .monthly(10))
        full.log(200)
        let empty = SavingsGoal(name: "Car", target: 100, plan: .monthly(10))
        let totals = SavingsTotals(goals: [full, empty])
        #expect(totals.saved == 200)
        #expect(totals.target == 200)
        #expect(totals.share == 0.5)
        #expect(SavingsTotals(goals: []).share == 0)
    }

    /// Checks a target of 600 at midday on 14 January 2026.
    private func progress(saved: Decimal, _ plan: SavingsPlan) throws -> SavingsProgress {
        SavingsProgress(
            target: 600,
            saved: saved,
            plan: plan,
            from: try calendar.day("2026-01-14").addingTimeInterval(12 * 3600),
            calendar: calendar
        )
    }
}
