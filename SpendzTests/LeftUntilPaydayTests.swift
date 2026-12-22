import Foundation
import Testing
@testable import Spendz

@MainActor
struct LeftUntilPaydayTests {
    private let calendar = Calendar.london

    @Test(arguments: [("2026-01-27", Decimal(900)), ("2026-01-28", 1000), ("2026-01-29", 1000)])
    func countsAPaymentOnlyWhenDueBeforePayday(due: String, expected: Decimal) throws {
        let left = try left(payday: 28, [payment(100, .yearly, due)], on: "2026-01-14")
        #expect(calendar.text(left.nextPayday) == "2026-01-28")
        #expect(left.amount == expected)
    }

    @Test func keepsCountingPaymentsThatHaveLeftSinceTheLastPayday() throws {
        let payments = try [
            payment(1, .yearly, "2025-12-27"),
            payment(10, .yearly, "2025-12-28"),
            payment(100, .yearly, "2026-01-13"),
        ]
        #expect(try left(payday: 28, payments, on: "2026-01-14").amount == 890)
    }

    @Test func startsANewPeriodOnPayday() throws {
        let payments = try [payment(10, .yearly, "2026-01-27"), payment(100, .yearly, "2026-01-28")]
        let dayBefore = try left(payday: 28, payments, on: "2026-01-27")
        #expect(calendar.text(dayBefore.nextPayday) == "2026-01-28")
        #expect(dayBefore.amount == 990)

        let onPayday = try left(payday: 28, payments, on: "2026-01-28")
        #expect(calendar.text(onPayday.nextPayday) == "2026-02-28")
        #expect(onPayday.amount == 900)
    }

    @Test func countsEveryDateOfAWeeklyPayment() throws {
        // Due on 1, 8, 15 and 22 January.
        #expect(try left(payday: 28, [payment(10, .weekly, "2026-01-01")], on: "2026-01-14").amount == 960)
    }

    @Test(arguments: [
        ("2026-02-10", "2026-02-28"),
        ("2026-02-28", "2026-03-31"),
        ("2026-03-30", "2026-03-31"),
        ("2026-03-31", "2026-04-30"),
        ("2028-02-10", "2028-02-29"),
        ("2026-12-31", "2027-01-31"),
    ])
    func paydayOnThe31stMovesToTheLastDayOfShorterMonths(today: String, expected: String) throws {
        #expect(try calendar.text(left(payday: 31, [], on: today).nextPayday) == expected)
    }

    @Test func goesBelowZeroWhenPaymentsAreHigher() throws {
        #expect(try left(payday: 28, [payment(1500, .monthly, "2026-01-20")], on: "2026-01-14").amount == -500)
    }

    /// Checks at midday with an income of 1000.
    private func left(payday: Int, _ payments: [Payment], on day: String) throws -> LeftUntilPayday {
        try #require(LeftUntilPayday(
            monthlyIncome: 1000,
            paydayOfMonth: payday,
            payments: payments,
            from: calendar.day(day).addingTimeInterval(12 * 3600),
            calendar: calendar
        ))
    }

    private func payment(_ amount: Decimal, _ frequency: PaymentFrequency, _ day: String) throws -> Payment {
        Payment(
            name: "Test",
            amount: amount,
            frequency: frequency,
            paymentDate: try calendar.day(day),
            type: .bill,
            category: .other
        )
    }
}
