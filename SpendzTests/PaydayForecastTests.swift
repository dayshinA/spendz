import Foundation
import Testing
@testable import Spendz

@MainActor
struct PaydayForecastTests {
    private let calendar = Calendar.london

    @Test func aDipBeforeOtherMoneyArrivesRecovers() throws {
        let gift = Income(name: "Aunt", amount: 300, tag: .gift, receivedOn: try calendar.day("2026-01-22"))
        let forecast = try #require(try forecast(200, others: [gift], payments: [payment(157, "2026-01-20")]))
        #expect(calendar.text(forecast.lowest.date) == "2026-01-20")
        #expect(forecast.lowest.balance == 43)
        #expect(forecast.shortfall == 0)
        #expect(forecast.firstShort == nil)
        #expect(forecast.days.last?.balance == 343)
    }

    @Test func everydaySpendingComesOffEachDay() throws {
        // 310 over the 31 days from 28 December to 28 January is 10 a day.
        let forecast = try #require(try forecast(100, spending: 310))
        #expect(forecast.days.count == 14)
        #expect(forecast.days.first?.balance == 90)
        #expect(forecast.firstShort.map { calendar.text($0.date) } == "2026-01-24")
        #expect(calendar.text(forecast.lowest.date) == "2026-01-27")
        #expect(forecast.shortfall == 40)
    }

    @Test func endingOnExactlyNothingIsNotShort() throws {
        // 1000 / 31 has no exact decimal, so the days have to be rounded.
        let spending = Decimal(1000)
        let whole = try #require(try forecast(1000, spending: spending, on: "2025-12-28"))
        #expect(whole.days.count == 31)
        #expect(whole.lowest.balance == 0)
        #expect(whole.firstShort == nil)
    }

    @Test func aPaymentDueTodayCountsUntilTheUserSaysItHasLeft() throws {
        let payments = [try payment(60, "2026-01-14")]
        #expect(try forecast(100, payments: payments)?.lowest.balance == 40)
        #expect(try forecast(100, payments: payments, todayHasLeft: true)?.lowest.balance == 100)
    }

    @Test(arguments: [("2026-01-13", 100), ("2026-01-27", 40), ("2026-01-28", 100)] as [(String, Decimal)])
    func countsOnlyPaymentsFromTodayUntilPayday(due: String, lowest: Decimal) throws {
        #expect(try forecast(100, payments: [payment(60, due, .yearly)])?.lowest.balance == lowest)
    }

    @Test func leavesOutCancelledPaymentsAndCountsOnlyTheUsersShare() throws {
        let cancelled = try payment(60, "2026-01-20")
        cancelled.cancelledAt = try calendar.day("2026-01-10")
        let shared = try payment(60, "2026-01-20")
        shared.ownShare = 20
        #expect(try forecast(100, payments: [cancelled, shared])?.lowest.balance == 80)
    }

    @Test func otherRegularIncomeArrivesOnEveryPaydayBeforeTheMainOne() throws {
        // Paid on 16 and 23 January. The 30th is after the main payday.
        let side = Income(name: "Side", amount: 30, schedule: .weekly, knownPayday: try calendar.day("2026-01-09"))
        let monthly = Income(name: "Rent share", amount: 200, paydayOfMonth: 20)
        let forecast = try #require(try forecast(100, others: [side, monthly]))
        #expect(forecast.days.filter { $0.moneyIn > 0 }.map { calendar.text($0.date) }
            == ["2026-01-16", "2026-01-20", "2026-01-23"])
        #expect(forecast.days.last?.balance == 360)
    }

    @Test func moneyArrivingTodayIsAlreadyInTheBalance() throws {
        let gift = Income(name: "Aunt", amount: 300, receivedOn: try calendar.day("2026-01-14"))
        #expect(try forecast(100, others: [gift])?.days.last?.balance == 100)
    }

    @Test func startsFromAnOverdrawnBalance() throws {
        let forecast = try #require(try forecast(-50))
        #expect(forecast.firstShort.map { calendar.text($0.date) } == "2026-01-14")
        #expect(forecast.shortfall == 50)
    }

    @Test func isNilWithoutAMainPayday() throws {
        let today = try calendar.day("2026-01-14")
        for incomes in [[], [Income(amount: 2000)]] {
            #expect(PaydayForecast(
                balance: 100, incomes: incomes, payments: [], everydaySpending: nil, from: today, calendar: calendar
            ) == nil)
        }
    }

    /// Checks at midday with 2,000 of main pay on the 28th.
    private func forecast(
        _ balance: Decimal, others: [Income] = [], payments: [Payment] = [], spending: Decimal? = nil,
        todayHasLeft: Bool = false, on day: String = "2026-01-14"
    ) throws -> PaydayForecast? {
        let mainPay = Income(name: "Job", amount: 2000, paydayOfMonth: 28, isMainPay: true)
        return PaydayForecast(
            balance: balance, incomes: [mainPay] + others, payments: payments, everydaySpending: spending,
            todayHasLeft: todayHasLeft, from: try calendar.day(day).addingTimeInterval(12 * 3600), calendar: calendar
        )
    }

    private func payment(_ amount: Decimal, _ day: String, _ frequency: PaymentFrequency = .monthly) throws -> Payment {
        Payment(
            name: "Test", amount: amount, frequency: frequency, paymentDate: try calendar.day(day),
            type: .bill, category: .other
        )
    }
}
