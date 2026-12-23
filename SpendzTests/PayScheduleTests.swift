import Foundation
import Testing
@testable import Spendz

@MainActor
struct PayScheduleTests {
    private let calendar = Calendar.london

    @Test(arguments: [
        (.weekly, 1300), (.fortnightly, 650), (.fourWeekly, 325), (.monthly, 300),
    ] as [(PaySchedule, Decimal)])
    func convertsPayToAMonthlyEquivalent(schedule: PaySchedule, expected: Decimal) {
        #expect(Income(amount: 300, schedule: schedule).monthlyAmount == expected)
    }

    /// Paid on Friday 2 January 2026.
    @Test(arguments: [
        (.weekly, "2026-01-14", "2026-01-09", "2026-01-16"),
        (.fortnightly, "2026-01-14", "2026-01-02", "2026-01-16"),
        (.fourWeekly, "2026-01-14", "2026-01-02", "2026-01-30"),
        // On payday itself, a new period has started.
        (.weekly, "2026-01-16", "2026-01-16", "2026-01-23"),
        (.fourWeekly, "2026-01-29", "2026-01-02", "2026-01-30"),
        (.fourWeekly, "2026-01-30", "2026-01-30", "2026-02-27"),
        // The known payday can still be to come.
        (.weekly, "2025-12-31", "2025-12-26", "2026-01-02"),
        (.fortnightly, "2025-12-19", "2025-12-19", "2026-01-02"),
        // The clocks go forward on 29 March.
        (.fortnightly, "2026-03-30", "2026-03-27", "2026-04-10"),
    ] as [(PaySchedule, String, String, String)])
    func findsThePaydaysEitherSideOfToday(
        schedule: PaySchedule, today: String, last: String, next: String
    ) throws {
        let income = Income(amount: 300, schedule: schedule, knownPayday: try calendar.day("2026-01-02"))
        let period = try #require(PayPeriod(income: income, on: noon(today), calendar: calendar))
        #expect(calendar.text(period.lastPayday) == last)
        #expect(calendar.text(period.nextPayday) == next)
    }

    @Test func findsTheNextMonthlyPayday() throws {
        let period = try #require(PayPeriod(
            income: Income(amount: 300, paydayOfMonth: 28), on: noon("2026-01-14"), calendar: calendar
        ))
        #expect(calendar.text(period.lastPayday) == "2025-12-28")
        #expect(calendar.text(period.nextPayday) == "2026-01-28")
    }

    @Test(arguments: PaySchedule.allCases)
    func hasNoPeriodWithoutAPayday(schedule: PaySchedule) {
        #expect(PayPeriod(income: Income(amount: 300, schedule: schedule), on: .now, calendar: calendar) == nil)
    }

    @Test func leftUntilPaydayTakesThisPeriodsPaymentsOffOnePay() throws {
        let payments = try ["2026-01-08", "2026-01-09", "2026-01-15", "2026-01-16"].map {
            Payment(
                name: "Test", amount: 10, frequency: .yearly, paymentDate: try calendar.day($0),
                type: .bill, category: .other
            )
        }
        let left = LeftUntilPayday(
            income: Income(amount: 300, schedule: .weekly, knownPayday: try calendar.day("2026-01-02")),
            payments: payments, from: try noon("2026-01-14"), calendar: calendar
        )
        #expect(left?.amount == 280)
    }

    private func noon(_ day: String) throws -> Date {
        try calendar.day(day).addingTimeInterval(12 * 3600)
    }
}
