import Foundation
import Testing
@testable import Spendz

@MainActor
struct PaymentScheduleTests {
    @Test(arguments: [
        ("2026-01-10", PaymentFrequency.monthly, "2026-01-10"),
        ("2026-01-09", .monthly, "2026-02-09"),
        ("2026-01-09", .yearly, "2027-01-09"),
        ("2028-05-01", .weekly, "2028-05-01"),
    ])
    func nextDateIsTodayOrTheFirstOneAfter(firstDate: String, frequency: PaymentFrequency, expected: String) throws {
        let calendar = Calendar.london
        let schedule = PaymentSchedule(
            firstDate: try calendar.day(firstDate), frequency: frequency, calendar: calendar
        )
        // Checks at midday, so a payment due today must still count.
        let next = try #require(schedule.nextDate(from: calendar.day("2026-01-10").addingTimeInterval(12 * 3600)))
        #expect(calendar.text(next) == expected)
    }

    @Test(arguments: zip(
        [PaymentFrequency.weekly, .fortnightly, .monthly, .quarterly, .yearly],
        [
            ["2026-01-08", "2026-01-15"],
            ["2026-01-15", "2026-01-29"],
            ["2026-02-01", "2026-03-01"],
            ["2026-04-01", "2026-07-01"],
            ["2027-01-01", "2028-01-01"],
        ]
    ))
    func repeatsAtEachFrequency(frequency: PaymentFrequency, expected: [String]) throws {
        let dates = try dates("2026-01-01", frequency, from: "2026-01-02", to: "2029-01-01")
        #expect(Array(dates.prefix(2)) == expected)
    }

    @Test func the31stMovesToTheLastDayOfShorterMonthsAndBack() throws {
        #expect(try dates("2026-01-31", .monthly, from: "2026-02-01", to: "2026-06-01")
            == ["2026-02-28", "2026-03-31", "2026-04-30", "2026-05-31"])
    }

    @Test func findsAShortMonthsPaymentWhenStartingOnItsLastDay() throws {
        #expect(try dates("2026-01-31", .monthly, from: "2026-02-28", to: "2026-03-01") == ["2026-02-28"])
    }

    @Test func quarterlyFromTheEndOfNovemberFallsInFebruary() throws {
        #expect(try dates("2026-11-30", .quarterly, from: "2026-12-01", to: "2027-06-01")
            == ["2027-02-28", "2027-05-30"])
    }

    @Test func monthlyUsesThe29thInALeapYear() throws {
        #expect(try dates("2027-12-31", .monthly, from: "2028-02-01", to: "2028-03-01") == ["2028-02-29"])
    }

    @Test func yearlyFromALeapDayReturnsToItInTheNextLeapYear() throws {
        #expect(try dates("2028-02-29", .yearly, from: "2029-01-01", to: "2033-01-01")
            == ["2029-02-28", "2030-02-28", "2031-02-28", "2032-02-29"])
    }

    @Test func weeklyCrossesALeapDayAndAYearBoundary() throws {
        #expect(try dates("2028-02-22", .weekly, from: "2028-02-23", to: "2028-03-08") == ["2028-02-29", "2028-03-07"])
        #expect(try dates("2026-12-24", .weekly, from: "2026-12-25", to: "2027-01-08") == ["2026-12-31", "2027-01-07"])
    }

    @Test func includesTheStartAndExcludesTheEnd() throws {
        #expect(try dates("2026-01-05", .weekly, from: "2026-01-05", to: "2026-01-12") == ["2026-01-05"])
    }

    @Test func hasNoDatesBeforeTheFirst() throws {
        #expect(try dates("2026-03-10", .monthly, from: "2026-01-01", to: "2026-03-10").isEmpty)
        #expect(try dates("2026-03-10", .monthly, from: "2026-01-01", to: "2026-04-01") == ["2026-03-10"])
    }

    @Test func staysOnTheSameDayWhenTheClocksChange() throws {
        // UK clocks go forward on 29 March 2026 and back on 25 October 2026.
        #expect(try dates("2026-03-27", .weekly, from: "2026-03-28", to: "2026-04-11") == ["2026-04-03", "2026-04-10"])
        #expect(try dates("2026-10-23", .weekly, from: "2026-10-24", to: "2026-11-07") == ["2026-10-30", "2026-11-06"])
    }

    /// Runs the schedule on "yyyy-MM-dd" days. The first date gets a time of day, as the form saves one.
    private func dates(
        _ first: String, _ frequency: PaymentFrequency, from start: String, to end: String
    ) throws -> [String] {
        let calendar = Calendar.london
        let schedule = PaymentSchedule(
            firstDate: try calendar.day(first).addingTimeInterval(15 * 3600),
            frequency: frequency,
            calendar: calendar
        )
        return try schedule.dates(from: calendar.day(start), to: calendar.day(end)).map(calendar.text)
    }
}
