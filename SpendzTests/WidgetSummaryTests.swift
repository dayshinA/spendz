import Foundation
import Testing
@testable import Spendz

/// What the home screen widgets show, with 2,000 of main pay on the 28th and today the 14th.
@MainActor
struct WidgetSummaryTests {
    private let calendar = Calendar.london
    private let barclays = Account(name: "Barclays")
    private let revolut = Account(name: "Revolut")
    private let job = Income(name: "Job", amount: 2000, paydayOfMonth: 28, isMainPay: true)

    @Test func showsTheSameFiguresAsHome() throws {
        try setBalance(500, for: barclays)
        let payments = [
            try payment("Gym", 30, "2026-01-15"),
            try payment("Rent", 600, "2026-01-20", share: 300),
        ]
        let summary = try summary(incomes: [job], payments: payments)
        #expect(summary.whatsLeft?.monthly == 1670)
        #expect(summary.untilPayday?.amount == 1670)
        #expect(summary.safeToSpend?.amount == 170)
        #expect(summary.safeToSpend.map { calendar.text($0.nextPayday) } == "2026-01-28")
        #expect(summary.short == nil)
    }

    @Test func warnsAboutTheFirstAccountToRunShort() throws {
        try setBalance(60, for: barclays)
        try setBalance(20, for: revolut)
        let payments = [
            try payment("Gym", 100, "2026-01-20", from: barclays),
            try payment("Phone", 35, "2026-01-16", from: revolut),
        ]
        let short = try #require(try summary([barclays, revolut], incomes: [job], payments: payments).short)
        #expect(short.accountName == "Revolut")
        #expect(short.amount == 15)
        #expect(calendar.text(short.date) == "2026-01-16")
    }

    @Test func listsTheNextThirtyDaysSoonestFirst() throws {
        let cancelled = try payment("Old", 5, "2026-01-16")
        cancelled.cancelledAt = try calendar.day("2026-01-10")
        let payments = [
            try payment("Too late", 5, "2026-02-13"),
            try payment("Last day", 7, "2026-02-12"),
            try payment("Weekly", 10, "2026-01-28", .fortnightly),
            try payment("Today", 20, "2026-01-14"),
            cancelled,
        ]
        let summary = try summary(payments: payments)
        // The fortnightly one leaves on the 28th and the 11th.
        #expect(summary.due.map(\.name) == ["Today", "Weekly", "Weekly", "Last day"])
        #expect(summary.dueTotal == 47)
        #expect(Set(summary.due.map(\.id)).count == 4)
    }

    @Test func aLaterDayOfTheTimelineMovesOn() throws {
        try setBalance(500, for: barclays)
        let gym = try payment("Gym", 30, "2026-01-15")
        let summary = try summary(incomes: [job], payments: [gym], on: "2026-01-17")
        // Already off the estimate, so it isn't taken off again.
        #expect(summary.safeToSpend?.amount == 470)
        #expect(summary.due.map { calendar.text($0.id.date) } == ["2026-02-15"])
    }

    @Test func leavesOutWhatTheUserHasNotAdded() throws {
        let empty = try summary()
        #expect(empty.whatsLeft == nil)
        #expect(empty.untilPayday == nil)
        #expect(empty.safeToSpend == nil)
        #expect(!empty.hasBalance)
        #expect(empty.due.isEmpty)

        // A balance without a payday isn't enough for safe to spend.
        try setBalance(500, for: barclays)
        let summary = try summary(incomes: [Income(amount: 2000)])
        #expect(summary.hasBalance)
        #expect(summary.safeToSpend == nil)
        #expect(summary.whatsLeft?.monthly == 2000)
        #expect(summary.untilPayday == nil)
    }

    @Test func linksLeadBackToTheirTab() throws {
        #expect(try WidgetLink(#require(WidgetLink.upcoming.url)) == .upcoming)
        #expect(try WidgetLink(#require(WidgetLink.home.url)) == .home)
        #expect(try WidgetLink(#require(URL(string: "https://upcoming"))) == nil)
    }

    // MARK: Helpers

    private func summary(
        _ accounts: [Account]? = nil, incomes: [Income] = [], payments: [Payment] = [], on day: String = "2026-01-14"
    ) throws -> WidgetSummary {
        WidgetSummary(
            profile: Profile(name: "Sam", country: .unitedKingdom, currency: .pound),
            accounts: accounts ?? [barclays], incomes: incomes, payments: payments,
            on: try calendar.noon(day), calendar: calendar
        )
    }

    private func setBalance(_ balance: Decimal, for account: Account) throws {
        account.setBalance(balance, on: try calendar.noon("2026-01-14"), isAfterPayments: false)
    }

    private func payment(
        _ name: String, _ amount: Decimal, _ day: String, _ frequency: PaymentFrequency = .monthly,
        share: Decimal? = nil, from account: Account? = nil
    ) throws -> Payment {
        let payment = Payment(
            name: name, amount: amount, ownShare: share, frequency: frequency, paymentDate: try calendar.day(day),
            type: .bill, category: .other
        )
        payment.paidFrom = account
        return payment
    }
}
