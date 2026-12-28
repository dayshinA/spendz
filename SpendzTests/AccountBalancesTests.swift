import Foundation
import Testing
@testable import Spendz

@MainActor
struct AccountBalancesTests {
    private let calendar = Calendar.london
    private let barclays = Account(name: "Barclays")
    private let revolut = Account(name: "Revolut")

    // MARK: The estimate

    @Test func aPaymentIsTakenOffOnceItsDayComes() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        let gym = try payment(30, "2026-01-15", from: barclays)
        #expect(try amount(barclays, on: "2026-01-14", payments: [gym]) == 500)
        #expect(try amount(barclays, on: "2026-01-15", payments: [gym]) == 470)
        #expect(try amount(barclays, on: "2026-02-15", payments: [gym]) == 440)
    }

    @Test func aPaydayIsAdded() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        let job = try income(2000, day: 28, into: barclays)
        #expect(try amount(barclays, on: "2026-01-27", incomes: [job]) == 500)
        #expect(try amount(barclays, on: "2026-01-28", incomes: [job]) == 2500)
    }

    @Test func oneOffMoneyIsAddedOnlyIfItArrivesAfterTheUpdate() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        let gifts = try ["2026-01-09", "2026-01-10", "2026-01-12"].map { day in
            let gift = Income(name: "Gift", amount: 50, receivedOn: try calendar.day(day))
            gift.paidInto = barclays
            return gift
        }
        #expect(try amount(barclays, on: "2026-01-14", incomes: gifts) == 550)
    }

    @Test func everydaySpendingComesOffForEachWholeDaySince() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        // 365 a month is 12 a day over a year.
        #expect(try amount(barclays, on: "2026-01-10", spending: 365, from: barclays) == 500)
        #expect(try amount(barclays, on: "2026-01-13", spending: 365, from: barclays) == 464)
        #expect(try amount(barclays, on: "2026-01-13", spending: 365, from: revolut) == 500)
    }

    @Test func aCorrectionReplacesTheEstimate() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        let gym = try payment(30, "2026-01-12", from: barclays)
        #expect(try amount(barclays, on: "2026-01-14", payments: [gym]) == 470)
        try setBalance(410, of: barclays, on: "2026-01-14")
        #expect(try amount(barclays, on: "2026-01-14", payments: [gym]) == 410)
        #expect(try amount(barclays, on: "2026-01-20", payments: [gym]) == 410)
    }

    @Test func aPaymentOnTheDayOfTheUpdateComesOffOnceAtMost() throws {
        let gym = try payment(30, "2026-01-10", from: barclays)
        try setBalance(500, of: barclays, on: "2026-01-10")
        #expect(try amount(barclays, on: "2026-01-10", payments: [gym]) == 500)
        #expect(try amount(barclays, on: "2026-01-11", payments: [gym]) == 470)
        try setBalance(470, of: barclays, on: "2026-01-10", isAfterPayments: true)
        #expect(try amount(barclays, on: "2026-01-11", payments: [gym]) == 470)
    }

    @Test func aCancelledPaymentCountsOnlyUpToTheDayItWasCancelled() throws {
        try setBalance(500, of: barclays, on: "2026-01-01")
        let gym = try payment(10, "2026-01-05", .weekly, from: barclays)
        gym.cancelledAt = try calendar.day("2026-01-13")
        #expect(try amount(barclays, on: "2026-01-31", payments: [gym]) == 480)
    }

    @Test func anAccountWithNoBalanceStaysWithoutOne() throws {
        let gym = try payment(30, "2026-01-12", from: barclays)
        let balances = try balances([barclays], on: "2026-01-14", payments: [gym])
        #expect(balances.items.count == 1)
        #expect(balances.items.first?.estimate == nil)
        #expect(balances.total == nil)
    }

    // MARK: Which account money belongs to

    @Test func eachAccountFollowsOnlyItsOwnMoney() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        try setBalance(100, of: revolut, on: "2026-01-12")
        let balances = try balances(
            [barclays, revolut], on: "2026-01-14",
            incomes: [try income(50, day: 13, into: revolut)],
            payments: [try payment(30, "2026-01-13", from: barclays), try payment(5, "2026-01-13")]
        )
        #expect(balances.items.map { $0.estimate?.amount } == [470, 150])
        #expect(balances.total == 620)
        #expect(balances.daysSinceUpdate == 4)
        #expect(balances.paymentsWithoutAccount == 1)
    }

    @Test func theOnlyCurrentAccountTakesWhatHasNoAccount() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        let savings = Account(name: "Pot", kind: .savings)
        let gym = try payment(30, "2026-01-12")
        let job = try income(100, day: 13)
        let alone = try balances(
            [barclays, savings], on: "2026-01-11", incomes: [job], payments: [gym], spending: 365
        )
        #expect(alone.paymentsWithoutAccount == 0)
        #expect(alone.incomesWithoutAccount.isEmpty)
        #expect(!alone.isSpendingWithoutAccount)
        #expect(alone.total == 488)

        // A card could be where they belong, so nothing is guessed.
        let withCard = try balances(
            [barclays, Account(name: "Amex", kind: .card)], on: "2026-01-14",
            incomes: [job], payments: [gym], spending: 365
        )
        #expect(withCard.items.count == 1)
        #expect(withCard.total == 500)
        #expect(withCard.paymentsWithoutAccount == 1)
        #expect(withCard.incomesWithoutAccount.count == 1)
        #expect(withCard.isSpendingWithoutAccount)
    }

    @Test func savingsAreEstimatedButLeftOutOfTheTotal() throws {
        let savings = Account(name: "Pot", kind: .savings)
        try setBalance(500, of: barclays, on: "2026-01-14")
        try setBalance(9000, of: savings, on: "2026-01-14")
        let balances = try balances([barclays, savings], on: "2026-01-14")
        #expect(balances.items.compactMap(\.estimate).count == 2)
        #expect(balances.total == 500)
    }

    // MARK: The payday check

    @Test func thePaydayCheckStartsFromTheCurrentAccounts() throws {
        try setBalance(500, of: barclays, on: "2026-01-10")
        try setBalance(100, of: revolut, on: "2026-01-14")
        let savings = Account(name: "Pot", kind: .savings)
        try setBalance(9000, of: savings, on: "2026-01-14")
        let payments = [
            try payment(30, "2026-01-12", from: barclays), try payment(200, "2026-01-20", from: barclays),
            try payment(75, "2026-01-21", from: savings),
        ]
        let forecast = try #require(try forecast([barclays, revolut, savings], on: "2026-01-14", payments: payments))
        #expect(forecast.startBalance == 570)
        #expect(forecast.lowest.balance == 370)
    }

    @Test func aPaymentDueTodayIsTakenOffOnceByTheEstimateOrTheCheck() throws {
        let gym = try payment(30, "2026-01-14", from: barclays)
        // The estimate has already taken it off.
        try setBalance(500, of: barclays, on: "2026-01-10")
        #expect(try forecast([barclays], on: "2026-01-14", payments: [gym])?.lowest.balance == 470)
        // Given today, so it is still to come.
        try setBalance(500, of: barclays, on: "2026-01-14")
        #expect(try forecast([barclays], on: "2026-01-14", payments: [gym])?.lowest.balance == 470)
        // Given today, after it left.
        try setBalance(500, of: barclays, on: "2026-01-14", isAfterPayments: true)
        #expect(try forecast([barclays], on: "2026-01-14", payments: [gym])?.lowest.balance == 500)
    }

    @Test func withoutSavedBalancesTheCheckNeedsATypedOne() throws {
        #expect(try forecast([barclays], on: "2026-01-14") == nil)
        let savings = Account(name: "Pot", kind: .savings)
        try setBalance(9000, of: savings, on: "2026-01-14")
        #expect(try forecast([barclays, savings], on: "2026-01-14") == nil)
    }

    // MARK: Helpers

    private func setBalance(
        _ balance: Decimal, of account: Account, on day: String, isAfterPayments: Bool = false
    ) throws {
        account.setBalance(balance, on: try calendar.noon(day), isAfterPayments: isAfterPayments)
    }

    private func balances(
        _ accounts: [Account], on day: String, incomes: [Income] = [], payments: [Payment] = [],
        spending: Decimal? = nil, from spendingAccount: Account? = nil
    ) throws -> AccountBalances {
        AccountBalances(
            accounts: accounts, incomes: incomes, payments: payments, everydaySpending: spending,
            spendingFrom: spendingAccount, on: try calendar.noon(day), calendar: calendar
        )
    }

    private func amount(
        _ account: Account, on day: String, incomes: [Income] = [], payments: [Payment] = [],
        spending: Decimal? = nil, from spendingAccount: Account? = nil
    ) throws -> Decimal? {
        try balances(
            [account, revolut], on: day, incomes: incomes, payments: payments,
            spending: spending, from: spendingAccount
        ).items.first?.estimate?.amount
    }

    /// Checks with 2,000 of main pay on the 28th, paid into the first account.
    private func forecast(_ accounts: [Account], on day: String, payments: [Payment] = []) throws -> PaydayForecast? {
        let job = try income(2000, day: 28, into: accounts.first)
        return PaydayForecast(
            balances: try balances(accounts, on: day, incomes: [job], payments: payments),
            incomes: [job], payments: payments, everydaySpending: nil, from: try calendar.noon(day), calendar: calendar
        )
    }

    private func income(_ amount: Decimal, day: Int, into account: Account? = nil) throws -> Income {
        let income = Income(name: "Job", amount: amount, paydayOfMonth: day)
        income.paidInto = account
        return income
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
