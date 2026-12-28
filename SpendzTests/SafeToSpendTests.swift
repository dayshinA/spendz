import Foundation
import Testing
@testable import Spendz

/// Shortfall warnings and safe to spend, with 2,000 of main pay on the 28th and today the 14th.
@MainActor
struct SafeToSpendTests {
    private let calendar = Calendar.london
    private let barclays = Account(name: "Barclays")
    private let revolut = Account(name: "Revolut")
    private let pot = Account(name: "Pot", kind: .savings)
    private let job = Income(name: "Job", amount: 2000, paydayOfMonth: 28, isMainPay: true)

    // MARK: Shortfalls

    @Test func oneAccountCanRunShortWhileTheTotalIsEnough() throws {
        try setBalances([(barclays, 60), (revolut, 500)])
        let payments = [try payment(100, "2026-01-15", from: barclays), try payment(50, "2026-01-20", from: revolut)]
        #expect(try safe([barclays, revolut], payments: payments)?.amount == 410)
        let short = try shortfalls([barclays, revolut], payments: payments)
        #expect(short.map(\.account.name) == ["Barclays"])
        #expect(short.first?.amount == 40)
        #expect(short.first.map { calendar.text($0.first.date) } == "2026-01-15")
        #expect(short.first?.cover?.name == "Revolut")
    }

    @Test func noAccountIsSuggestedUnlessItCanSpareAllOfIt() throws {
        // Revolut has 45 today, but only 35 once its own payment has left.
        try setBalances([(barclays, 60), (revolut, 45)])
        let payments = [try payment(100, "2026-01-15", from: barclays), try payment(10, "2026-01-20", from: revolut)]
        let short = try shortfalls([barclays, revolut], payments: payments)
        #expect(short.count == 1)
        #expect(short.first?.cover == nil)
    }

    @Test func theSameSpareMoneyIsNotSuggestedTwice() throws {
        let monzo = Account(name: "Monzo")
        try setBalances([(barclays, 0), (monzo, 0), (revolut, 50)])
        let payments = [try payment(40, "2026-01-20", from: barclays), try payment(40, "2026-01-16", from: monzo)]
        let short = try shortfalls([barclays, monzo, revolut], payments: payments)
        #expect(short.map(\.account.name) == ["Monzo", "Barclays"])
        #expect(short.map { $0.cover?.name } == ["Revolut", nil])
    }

    @Test func savingsCoverOnlyWhenNoCurrentAccountCan() throws {
        try setBalances([(barclays, 0), (revolut, 50), (pot, 9000)])
        #expect(try shortfalls([barclays, revolut, pot], payments: [payment(40, "2026-01-20", from: barclays)])
            .first?.cover?.name == "Revolut")
        #expect(try shortfalls([barclays, revolut, pot], payments: [payment(60, "2026-01-20", from: barclays)])
            .first?.cover?.name == "Pot")
    }

    @Test(arguments: [("2026-01-19", 0), ("2026-01-20", 0), ("2026-01-21", 1)])
    func payArrivingBeforeThePaymentCoversIt(paidOn: String, warnings: Int) throws {
        try setBalances([(barclays, 60)])
        let side = Income(name: "Side", amount: 100, receivedOn: try calendar.day(paidOn))
        side.paidInto = barclays
        let short = try shortfalls(
            [barclays, revolut], incomes: [job, side], payments: [payment(100, "2026-01-20", from: barclays)]
        )
        #expect(short.count == warnings)
    }

    @Test func aPaymentDueOnPaydayIsNotShort() throws {
        try setBalances([(barclays, 60)])
        #expect(try shortfalls([barclays], payments: [payment(100, "2026-01-28", from: barclays)]).isEmpty)
        #expect(try shortfalls([barclays], payments: [payment(100, "2026-01-27", from: barclays)]).count == 1)
    }

    @Test func laterPaymentsAddToWhatIsNeeded() throws {
        try setBalances([(barclays, 60)])
        let payments = [try payment(100, "2026-01-15", from: barclays), try payment(25, "2026-01-20", from: barclays)]
        let short = try #require(try shortfalls([barclays], payments: payments).first)
        #expect(short.firstAmount == 40)
        #expect(short.amount == 65)
    }

    @Test func everydaySpendingCountsUpToAPaymentButNeverWarnsByItself() throws {
        // 310 over the 31 days between paydays is 10 a day.
        try setBalances([(barclays, 100)])
        #expect(try shortfalls([barclays], spending: 310).isEmpty)
        #expect(try shortfalls([barclays], payments: [payment(30, "2026-01-15", from: barclays)], spending: 310).isEmpty)
        // 70 has been spent by the end of the 20th.
        let short = try shortfalls([barclays], payments: [payment(50, "2026-01-20", from: barclays)], spending: 310)
        #expect(short.first?.amount == 20)
    }

    @Test func aPaymentDueTodayIsTakenOffOnlyOnce() throws {
        let gym = try payment(60, "2026-01-14", from: barclays)
        try setBalances([(barclays, 100)])
        #expect(try shortfalls([barclays], payments: [gym]).isEmpty)
        #expect(try safe([barclays], payments: [gym])?.amount == 40)
        // The user said it had left, so the balance already shows it.
        barclays.setBalance(40, on: try calendar.noon("2026-01-14"), isAfterPayments: true)
        #expect(try shortfalls([barclays], payments: [gym]).isEmpty)
        #expect(try safe([barclays], payments: [gym])?.amount == 40)
        // Off the estimate, as the balance is from before.
        barclays.setBalance(100, on: try calendar.noon("2026-01-10"), isAfterPayments: false)
        #expect(try shortfalls([barclays], payments: [gym]).isEmpty)
        #expect(try safe([barclays], payments: [gym])?.amount == 40)
    }

    @Test func aPaymentWithNoAccountWarnsAboutNoneButIsNotSafeToSpend() throws {
        try setBalances([(barclays, 60), (revolut, 60)])
        let payments = [try payment(100, "2026-01-15")]
        #expect(try shortfalls([barclays, revolut], payments: payments).isEmpty)
        #expect(try safe([barclays, revolut], payments: payments)?.amount == 20)
        // With one current account, it can only leave from there.
        #expect(try shortfalls([barclays], payments: payments).first?.amount == 40)
    }

    // MARK: Safe to spend

    @Test func savingsAreLeftOutOfSafeToSpend() throws {
        try setBalances([(barclays, 300), (pot, 9000)])
        let payments = [try payment(100, "2026-01-15", from: barclays), try payment(75, "2026-01-15", from: pot)]
        // Everyday spending isn't taken off, as it is what the money is for.
        let safe = try #require(try safe([barclays, pot], payments: payments, spending: 310))
        #expect(safe.amount == 200)
        #expect(safe.balances.map(\.account.name) == ["Barclays"])
        #expect(calendar.text(safe.nextPayday) == "2026-01-28")
    }

    @Test func safeToSpendCountsEveryDateBeforePaydayAndNoMoneyStillToCome() throws {
        try setBalances([(barclays, 300)])
        // Leaves on the 15th and 22nd, then after payday.
        let weekly = try payment(30, "2026-01-15", .weekly, from: barclays)
        let gift = Income(name: "Gift", amount: 50, receivedOn: try calendar.day("2026-01-20"))
        #expect(try safe([barclays], incomes: [job, gift], payments: [weekly])?.amount == 240)
        #expect(try safe([barclays], payments: [weekly, payment(500, "2026-01-20", from: barclays)])?.amount == -260)
    }

    @Test func nothingIsShownWithoutABalanceOrAPayday() throws {
        let payments = [try payment(100, "2026-01-15", from: barclays)]
        #expect(try safe([barclays], payments: payments) == nil)
        #expect(try shortfalls([barclays], payments: payments).isEmpty)
        try setBalances([(barclays, 60)])
        for incomes in [[], [Income(amount: 2000)]] {
            #expect(try safe([barclays], incomes: incomes, payments: payments) == nil)
            #expect(try shortfalls([barclays], incomes: incomes, payments: payments).isEmpty)
        }
    }

    // MARK: Helpers

    private func setBalances(_ balances: [(Account, Decimal)]) throws {
        for (account, balance) in balances {
            account.setBalance(balance, on: try calendar.noon("2026-01-14"), isAfterPayments: false)
        }
    }

    private func balances(
        _ accounts: [Account], _ incomes: [Income], _ payments: [Payment], _ spending: Decimal?
    ) throws -> AccountBalances {
        AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments, everydaySpending: spending,
            spendingFrom: nil, on: try calendar.noon("2026-01-14"), calendar: calendar
        )
    }

    private func shortfalls(
        _ accounts: [Account], incomes: [Income]? = nil, payments: [Payment] = [], spending: Decimal? = nil
    ) throws -> [AccountShortfall] {
        let incomes = incomes ?? [job]
        return try balances(accounts, incomes, payments, spending)
            .shortfalls(until: incomes.mainPay, from: calendar.noon("2026-01-14"), calendar: calendar)
    }

    private func safe(
        _ accounts: [Account], incomes: [Income]? = nil, payments: [Payment], spending: Decimal? = nil
    ) throws -> SafeToSpend? {
        let incomes = incomes ?? [job]
        return SafeToSpend(
            balances: try balances(accounts, incomes, payments, spending), incomes: incomes, payments: payments,
            from: try calendar.noon("2026-01-14"), calendar: calendar
        )
    }

    private func payment(
        _ amount: Decimal, _ day: String, _ frequency: PaymentFrequency = .monthly, from account: Account? = nil
    ) throws -> Payment {
        let payment = Payment(
            name: "Test", amount: amount, frequency: frequency, paymentDate: try calendar.day(day),
            type: .bill, category: .other
        )
        payment.paidFrom = account
        return payment
    }
}
