import Foundation
import Testing
@testable import Spendz

@MainActor
struct UpcomingPaymentsTests {
    private let calendar = Calendar.london

    @Test func weekRunsFromTodayToSunday() throws {
        // 14 January 2026 is a Wednesday.
        let payments = try [
            payment("Yesterday", 1, .monthly, "2026-01-13"),
            payment("Today", 2, .monthly, "2026-01-14"),
            payment("Sunday", 4, .monthly, "2026-01-18"),
            payment("Next Monday", 8, .monthly, "2026-01-19"),
        ]
        let week = try upcoming(payments, .week, on: "2026-01-14")
        #expect(week.items.map(\.payment.name) == ["Today", "Sunday"])
        #expect(week.total == 6)
    }

    @Test func monthCountsEveryRemainingDateSoonestFirst() throws {
        let payments = try [
            payment("Rent", 100, .monthly, "2025-08-31"),
            payment("Gym", 5, .weekly, "2026-01-01"),
        ]
        let month = try upcoming(payments, .month, on: "2026-01-20")
        #expect(month.items.map { calendar.text($0.date) } == ["2026-01-22", "2026-01-29", "2026-01-31"])
        #expect(month.items.map(\.payment.name) == ["Gym", "Gym", "Rent"])
        #expect(Set(month.items.map(\.id)).count == 3)
        #expect(month.total == 110)
    }

    @Test func weekContinuesIntoTheNewYearButMonthDoesNot() throws {
        // 30 December 2026 is a Wednesday.
        let payments = try [payment("Phone", 20, .monthly, "2026-01-01")]
        #expect(try upcoming(payments, .week, on: "2026-12-30").items.map { calendar.text($0.date) } == ["2027-01-01"])
        #expect(try upcoming(payments, .month, on: "2026-12-30").items.isEmpty)
    }

    @Test func groupsPaymentsDueOnTheSameDay() throws {
        let payments = try [
            payment("Rent", 100, .monthly, "2026-01-15"),
            payment("Gym", 5, .weekly, "2026-01-08"),
            payment("Phone", 20, .monthly, "2026-01-16"),
        ]
        let days = try upcoming(payments, .week, on: "2026-01-14").days
        #expect(days.map { calendar.text($0.date) } == ["2026-01-15", "2026-01-16"])
        #expect(days.map { $0.items.map(\.payment.name) } == [["Gym", "Rent"], ["Phone"]])
    }

    @Test(arguments: UpcomingPeriod.allCases)
    func nothingIsDueWithoutPayments(period: UpcomingPeriod) throws {
        let none = try upcoming([], period, on: "2026-01-14")
        #expect(none.items.isEmpty)
        #expect(none.total == 0)
    }

    /// Checks at midday, so a payment due today must still count after midnight.
    private func upcoming(_ payments: [Payment], _ period: UpcomingPeriod, on day: String) throws -> UpcomingPayments {
        UpcomingPayments(
            payments: payments,
            in: period,
            from: try calendar.day(day).addingTimeInterval(12 * 3600),
            calendar: calendar
        )
    }

    private func payment(
        _ name: String, _ amount: Decimal, _ frequency: PaymentFrequency, _ day: String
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
