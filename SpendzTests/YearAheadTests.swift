import Foundation
import Testing
@testable import Spendz

/// Today is midday on 14 January 2026, so the months run from January to December.
@MainActor
struct YearAheadTests {
    private let calendar = Calendar.london

    @Test func aYearlyPaymentLandsOnceInItsMonth() throws {
        let year = try yearAhead([payment(120, .yearly, "2024-03-31")])
        #expect(year.months.count == 12)
        #expect(year.months.filter { !$0.items.isEmpty }.map { calendar.text($0.start) } == ["2026-03-01"])
        #expect(year.months[2].total == 120)
    }

    @Test func coversAllOfThisMonthAndNoneOfTheSameMonthNextYear() throws {
        // Already paid this month, so its next date is in January 2027.
        let year = try yearAhead([payment(120, .yearly, "2025-01-05")])
        #expect(year.months.map(\.total) == [120] + Array(repeating: 0, count: 11))
        #expect(year.yearlyBills.map { calendar.text($0.date) } == ["2027-01-05"])
    }

    @Test func theBarsAddUpToTheYearsPayments() throws {
        let year = try yearAhead([
            payment(1, .weekly, "2026-01-01"), // 53 Thursdays in 2026.
            payment(100, .monthly, "2025-08-31"),
            payment(1000, .quarterly, "2025-11-30"),
            payment(10000, .yearly, "2025-06-10"),
        ])
        #expect(year.total == 15253) // 53 + 1200 + 4000 + 10000
        #expect(year.months.reduce(0) { $0 + $1.total } == year.total)
        // The 30th of February is moved to the 28th, not to March.
        #expect(year.months.indices.filter { year.months[$0].total > 1000 } == [1, 4, 5, 7, 10])
    }

    @Test func pointsOutMonthsAFifthAboveAverage() throws {
        let year = try yearAhead([
            payment(100, .monthly, "2025-01-01"),
            payment(60, .yearly, "2025-10-01", name: "Insurance"),
        ])
        #expect(year.monthlyAverage == 105)
        #expect(year.months.indices.filter { year.months[$0].isExpensive } == [9])
        #expect(year.months[9].occasionalPayments.map(\.name) == ["Insurance"])
    }

    @Test func aMonthWithAFifthWeeklyPaymentIsNotExpensive() throws {
        let year = try yearAhead([payment(10, .weekly, "2025-01-02")])
        #expect(year.months.contains { $0.items.count == 5 })
        #expect(!year.months.contains { $0.isExpensive })
    }

    @Test func setsAsideATwelfthOfYearlyBillsOnly() throws {
        let shared = try payment(200, .yearly, "2025-10-01")
        shared.ownShare = 120
        let cancelled = try payment(1000, .yearly, "2025-10-01")
        cancelled.cancelledAt = try calendar.day("2026-01-10")
        // Still active, but it ends before its next date.
        let ending = try payment(1000, .yearly, "2025-10-01")
        ending.endDate = try calendar.day("2026-09-30")
        let year = try yearAhead([
            shared, cancelled, ending,
            payment(240, .yearly, "2025-03-01"),
            payment(30, .quarterly, "2025-03-01"),
        ])
        #expect(year.monthlySetAside == 30)
        #expect(year.total == 480) // 120 + 240 + 120
    }

    @Test func noPaymentsCostNothing() throws {
        let year = try yearAhead([])
        #expect(year.months.map(\.total) == Array(repeating: 0, count: 12))
        #expect(!year.months.contains { $0.isExpensive })
        #expect(year.monthlySetAside == 0)
    }

    @Test func oneOffMoneyCountsOnlyInTheMonthItArrives() throws {
        let year = try yearAhead([payment(100, .monthly, "2025-01-01")], incomes: [
            Income(name: "Job", amount: 1000),
            Income(name: "Aunt", amount: 50, tag: .gift, receivedOn: try calendar.day("2026-03-31")),
            Income(name: "Old gift", amount: 70, tag: .gift, receivedOn: try calendar.day("2025-12-31")),
        ])
        #expect(year.months.map(\.income) == [1000, 1000, 1050] + Array(repeating: 1000, count: 9))
        #expect(year.months[2].left == 950)
        #expect(!year.months.contains { $0.isTight })
    }

    @Test func aMonthCostingMoreThanItsIncomeIsTight() throws {
        let payments = try [payment(900, .monthly, "2025-01-01"), payment(150, .yearly, "2025-10-01")]
        let year = try yearAhead(payments, incomes: [Income(name: "Job", amount: 1000)])
        #expect(year.months.indices.filter { year.months[$0].isTight } == [9])
        #expect(year.months[9].left == -50)

        // One-off money alone isn't an income to measure every month against.
        let gift = Income(name: "Gift", amount: 50, receivedOn: try calendar.day("2026-01-02"))
        #expect(try yearAhead(payments, incomes: [gift]).months.allSatisfy { $0.income == nil && !$0.isTight })
    }

    @Test(arguments: ["2026-01-02", "2025-06-06", "2027-04-02"])
    func weeklyPayCountsItsRealPaydays(knownPayday: String) throws {
        // Fridays: five in January, May, July and October 2026.
        let pay = Income(name: "Job", amount: 100, schedule: .weekly, knownPayday: try calendar.day(knownPayday))
        let year = try yearAhead([], incomes: [pay])
        #expect(year.months.map(\.income) == [500, 400, 400, 400, 500, 400, 500, 400, 400, 500, 400, 400])
    }

    private func yearAhead(_ payments: [Payment], incomes: [Income] = []) throws -> YearAhead {
        YearAhead(
            payments: payments,
            incomes: incomes,
            from: try calendar.day("2026-01-14").addingTimeInterval(12 * 3600),
            calendar: calendar
        )
    }

    private func payment(
        _ amount: Decimal, _ frequency: PaymentFrequency, _ day: String, name: String = "Test"
    ) throws -> Payment {
        Payment(
            name: name,
            amount: amount,
            frequency: frequency,
            paymentDate: try calendar.day(day),
            type: .bill,
            category: .other
        )
    }
}
