import Foundation
import Testing
@testable import Spendz

/// Every goal has a target of 1,200 and is checked on 14 May 2026.
@MainActor
struct SavingsInsightTests {
    private let calendar = Calendar.london

    @Test func isOnTrackWhenThePaceMeetsTheMonthlyAmount() throws {
        let insight = try insight(.monthly(100), logged: ["2026-02-10": 100, "2026-03-10": 100, "2026-04-10": 100])
        #expect(insight.status == .onTrack)
        #expect(insight.monthlyPace == 100)
        // 900 is left, so nine more months.
        #expect(text(insight.expectedFinish) == "2027-02-14")
    }

    @Test func isBehindWhenThePaceIsTooSlow() throws {
        let insight = try insight(.monthly(100), logged: ["2026-02-10": 100, "2026-03-10": 60, "2026-04-10": 40])
        #expect(insight.status == .behind)
        #expect(insight.monthlyPace == 50)
        #expect(text(insight.expectedFinish) == "2028-01-14")
    }

    @Test(arguments: [
        // 900 is left. By 1 February that is nine months of 100, and the date is never overshot.
        ("2027-02-01", SavingsInsight.Status.onTrack, "2027-02-01"),
        ("2027-12-01", .onTrack, "2027-02-14"),
        ("2026-11-14", .behind, "2027-02-14"),
    ])
    func comparesThePaceWithTheChosenDate(date: String, status: SavingsInsight.Status, finish: String) throws {
        let insight = try insight(
            .by(calendar.day(date)), logged: ["2026-02-10": 100, "2026-03-10": 100, "2026-04-10": 100]
        )
        #expect(insight.status == status)
        #expect(text(insight.expectedFinish) == finish)
    }

    @Test func aFinishedGoalHasNothingLeftToWorkOut() throws {
        let insight = try insight(.monthly(100), logged: ["2026-03-10": 1200], extra: 50)
        #expect(insight.status == .reached)
        #expect(insight.expectedFinish == nil)
        #expect(insight.finishAfterCancelling == nil)
        #expect(insight.monthsSooner == nil)
    }

    @Test func aGoalPastItsDateStillHasAFinishDateAtItsPace() throws {
        let plan = SavingsPlan.by(try calendar.day("2026-05-13"))
        let saving = try insight(plan, logged: ["2026-02-10": 100, "2026-03-10": 100, "2026-04-10": 100])
        #expect(saving.status == .pastDate)
        #expect(text(saving.expectedFinish) == "2027-02-14")

        let empty = try insight(plan, logged: [:], extra: 100)
        #expect(empty.status == .pastDate)
        #expect(empty.expectedFinish == nil)
        #expect(empty.monthsSooner == nil)
        #expect(text(empty.finishAfterCancelling) == "2027-05-14")
    }

    @Test(arguments: [[:], ["2026-05-02": 200], ["2026-04-02": 200]] as [[String: Decimal]])
    func isTooSoonToTellBeforeAFullMonth(logged: [String: Decimal]) throws {
        let date = try calendar.day("2027-05-14")
        let insight = try insight(.by(date), logged: logged)
        // April is the first month, so its only full month since then hasn't ended.
        #expect(insight.status == .tooSoon)
        #expect(insight.monthlyPace == nil)
        #expect(insight.expectedFinish == date)
    }

    @Test func paceUsesTheLastThreeFullMonths() throws {
        let insight = try insight(.monthly(50), logged: [
            "2025-12-10": 500, "2026-01-10": 200, "2026-02-10": 90, "2026-04-10": 60, "2026-05-10": 100,
        ])
        // March had nothing. December, January and the unfinished May are left out.
        #expect(insight.monthlyPace == 50)
    }

    @Test func hasNoFinishDateWhenMoreIsTakenOutThanPutIn() throws {
        let logged: [String: Decimal] = ["2026-03-10": 300, "2026-04-10": -50]
        let insight = try insight(.monthly(100), logged: logged, extra: 150)
        #expect(insight.status == .behind)
        #expect(insight.monthlyPace == -50)
        #expect(insight.expectedFinish == nil)
        // 950 is left, at 100 a month once the money taken out is covered.
        #expect(text(insight.finishAfterCancelling) == "2027-03-14")
        #expect(insight.monthsSooner == nil)
    }

    @Test(arguments: [(Decimal(100), 6), (50, 4), (1, 0)])
    func cancellingGetsThereSooner(extra: Decimal, sooner: Int) throws {
        // Twelve months at 100 a month, going by the plan.
        #expect(try insight(.monthly(100), logged: [:], extra: extra).monthsSooner == sooner)
    }

    @Test func nothingFlaggedMakesNoDifference() throws {
        let insight = try insight(.monthly(100), logged: [:])
        #expect(insight.finishAfterCancelling == nil)
        #expect(insight.monthsSooner == nil)
    }

    @Test func flaggedPaymentsThatFundAGoalFreeUpNothing() {
        let payments = ["Gym", "Savings"].map {
            Payment(
                name: $0, amount: 30, frequency: .monthly, paymentDate: .now,
                type: .standingOrder, category: .other, isCancelSoon: true
            )
        }
        let goal = SavingsGoal(name: "Holiday", target: 600, plan: .monthly(30))
        goal.fundedBy = payments[1]
        let flagged = FlaggedPayments(payments: payments, on: .now)
        #expect(flagged.saving.monthlyCost == 60)
        #expect(flagged.monthlyForGoals == 30)
    }

    @Test func addsUpEachMonthAcrossAYearEnd() throws {
        let entries = try [
            ("2025-10-31", 999), ("2025-11-01", 20), ("2025-11-30", 30), ("2026-01-01", 40), ("2026-01-31", -50),
        ].map { SavingsEntry(amount: $1, date: try calendar.day($0)) }
        let months = MonthlySavings(
            entries: entries, monthCount: 3, from: try calendar.day("2026-01-31"), calendar: calendar
        ).months
        #expect(months.map { calendar.text($0.start) } == ["2025-11-01", "2025-12-01", "2026-01-01"])
        #expect(months.map(\.saved) == [50, 0, -10])
    }

    private func insight(
        _ plan: SavingsPlan, logged: [String: Decimal], extra: Decimal = 0
    ) throws -> SavingsInsight {
        let goal = SavingsGoal(name: "Holiday", target: 1200, plan: plan)
        for (day, amount) in logged { goal.log(amount, on: try calendar.day(day)) }
        return SavingsInsight(
            goal: goal, extraMonthly: extra, from: try calendar.day("2026-05-14"), calendar: calendar
        )
    }

    private func text(_ date: Date?) -> String? {
        date.map(calendar.text)
    }
}
