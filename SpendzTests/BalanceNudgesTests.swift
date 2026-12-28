import Foundation
import Testing
@testable import Spendz

/// Balance notifications, planned at noon on Wednesday 14 January 2026 with a balance from the 10th.
@MainActor
struct BalanceNudgesTests {
    private let calendar = Calendar.london
    private let barclays = Account(name: "Barclays")

    // MARK: The three moments

    @Test func asksTwoDaysBeforeABillInTheEvening() throws {
        let items = try nudges([payment("Rent", 800, "2026-01-22")])
        let first = try #require(items.first)
        #expect(calendar.text(first.sendAt) == "2026-01-20")
        #expect(calendar.component(.hour, from: first.sendAt) == 18)
        #expect(try first.kind == .bills([bill("Rent", 800, "2026-01-22")]))
    }

    @Test func asksOnEachMainPayday() throws {
        let job = Income(name: "Job", amount: 500, schedule: .fortnightly, knownPayday: try calendar.day("2026-01-02"), isMainPay: true)
        let side = Income(name: "Side", amount: 50, paydayOfMonth: 18)
        let items = try nudges(incomes: [job, side]).filter { $0.kind == .payday(amount: 500) }
        #expect(items.map { calendar.text($0.sendAt) } == ["2026-01-16", "2026-01-30", "2026-02-13"])
    }

    @Test func asksOnPaydayItselfOnlyUntilTheTimeHasPassed() throws {
        let job = Income(name: "Job", amount: 500, paydayOfMonth: 14, isMainPay: true)
        #expect(try calendar.text(#require(nudges(incomes: [job]).first).sendAt) == "2026-01-14")
        let evening = try calendar.day("2026-01-14").addingTimeInterval(18 * 3600)
        #expect(try nudges(incomes: [job], from: evening).allSatisfy { calendar.text($0.sendAt) != "2026-01-14" })
    }

    @Test func asksEveryTenDaysWithoutAnUpdate() throws {
        let items = try nudges()
        #expect(items.map { calendar.text($0.sendAt) } == ["2026-01-20", "2026-01-30", "2026-02-09"])
        #expect(items.map(\.kind) == [10, 20, 30].map { .quiet(daysSinceUpdate: $0) })
    }

    @Test func aQuietNudgeIsSkippedNearAnother() throws {
        let days = try nudges([payment("Rent", 800, "2026-01-23", .yearly)]).map { calendar.text($0.sendAt) }
        // The 20th is a day before the bill's.
        #expect(days == ["2026-01-21", "2026-01-30", "2026-02-09"])
    }

    // MARK: Weekly limit

    @Test func neverSendsMoreThanTwoInAnySevenDays() throws {
        let weekly = try (15...21).map { try payment("Bill \($0)", Decimal($0), "2026-01-\($0)", .weekly) }
        let job = Income(name: "Job", amount: 500, schedule: .weekly, knownPayday: try calendar.day("2026-01-16"), isMainPay: true)
        let days = try nudges(weekly, incomes: [job]).map { calendar.startOfDay(for: $0.sendAt) }
        #expect(days.count > 6)
        for (first, third) in zip(days, days.dropFirst(2)) {
            #expect(try #require(calendar.dateComponents([.day], from: first, to: third).day) >= 7)
        }
    }

    @Test func theLimitKeepsPaydayAndTheDearestBill() throws {
        let job = Income(name: "Job", amount: 500, paydayOfMonth: 20, isMainPay: true)
        let payments = [
            try payment("Films", 5, "2026-01-18", .yearly), try payment("Rent", 800, "2026-01-21", .yearly),
            try payment("Gym", 30, "2026-01-26", .yearly),
        ]
        let week = try nudges(payments, incomes: [job]).prefix { calendar.text($0.sendAt) <= "2026-01-24" }
        #expect(week.map { calendar.text($0.sendAt) } == ["2026-01-19", "2026-01-20"])
    }

    @Test func onesAlreadySentCountTowardsTheLimit() throws {
        let payments = [try payment("Rent", 800, "2026-01-18", .yearly)]
        #expect(try calendar.text(#require(nudges(payments).first).sendAt) == "2026-01-16")
        #expect(try nudges(payments, sent: ["2026-01-11", "2026-01-13"]).allSatisfy { calendar.text($0.sendAt) != "2026-01-16" })
        // The 9th is a week before.
        #expect(try calendar.text(#require(nudges(payments, sent: ["2026-01-09", "2026-01-13"]).first).sendAt) == "2026-01-16")
    }

    @Test func onlyThePastWeeksNudgesAreKept() throws {
        let dates = try ["2026-01-06", "2026-01-08", "2026-01-13", "2026-01-15"].map { try calendar.noon($0) }
        let recent = BalanceNudges.recent(dates, on: try calendar.noon("2026-01-14"), calendar: calendar)
        #expect(recent.map { calendar.text($0) } == ["2026-01-08", "2026-01-13"])
    }

    // MARK: Recent updates

    @Test(arguments: [("2026-01-13", true), ("2026-01-14", false)])
    func aRecentUpdateSkipsABill(updated: String, isSent: Bool) throws {
        // Would be sent on the 16th.
        let items = try nudges([payment("Rent", 800, "2026-01-18", .yearly)], updated: updated)
        #expect(items.contains { calendar.text($0.sendAt) == "2026-01-16" } == isSent)
    }

    @Test func aRecentUpdateSkipsPayday() throws {
        let job = Income(name: "Job", amount: 500, paydayOfMonth: 16, isMainPay: true)
        #expect(try calendar.text(#require(nudges(incomes: [job], updated: "2026-01-13").first).sendAt) == "2026-01-16")
        #expect(try calendar.text(#require(nudges(incomes: [job], updated: "2026-01-14").first).sendAt) != "2026-01-16")
    }

    @Test func aBillGoesByTheAccountItLeaves() throws {
        let revolut = Account(name: "Revolut")
        revolut.setBalance(50, on: try calendar.noon("2026-01-14"), isAfterPayments: false)
        let payments = [try payment("Rent", 800, "2026-01-18", .yearly, from: barclays)]
        let fresh = [try payment("Films", 5, "2026-01-18", .yearly, from: revolut)]
        #expect(try nudges(payments, accounts: [barclays, revolut]).contains { calendar.text($0.sendAt) == "2026-01-16" })
        #expect(try !nudges(fresh, accounts: [barclays, revolut]).contains { calendar.text($0.sendAt) == "2026-01-16" })
    }

    // MARK: Bills

    @Test func billsCloseTogetherShareOne() throws {
        let payments = [
            try payment("Rent", 800, "2026-01-22", .yearly), try payment("Gym", 30, "2026-01-23", .yearly),
            try payment("Films", 5, "2026-01-24", .yearly),
        ]
        let items = try nudges(payments)
        #expect(calendar.text(items[0].sendAt) == "2026-01-20")
        #expect(try items[0].kind == .bills([bill("Rent", 800, "2026-01-22"), bill("Gym", 30, "2026-01-23")]))
        #expect(calendar.text(items[1].sendAt) == "2026-01-22")
        #expect(try items[1].kind == .bills([bill("Films", 5, "2026-01-24")]))
    }

    @Test func aBillSharedWithOneAlreadySentIsNotAskedAboutAgain() throws {
        // Sent on the 13th for a bill on the 15th, and this one the day after.
        let payments = [try payment("Gym", 30, "2026-01-16", .yearly)]
        let morning = try calendar.day("2026-01-14").addingTimeInterval(9 * 3600)
        #expect(try calendar.text(#require(nudges(payments, from: morning).first).sendAt) == "2026-01-14")
        #expect(try nudges(payments, sent: ["2026-01-13"], from: morning).allSatisfy { calendar.text($0.sendAt) != "2026-01-14" })
    }

    @Test func cardAndCancelledPaymentsAreLeftOut() throws {
        let card = Account(name: "Amex", kind: .card)
        let cancelled = try payment("Films", 5, "2026-01-18", .yearly)
        cancelled.cancelledAt = try calendar.day("2026-01-12")
        let items = try nudges([payment("Shop", 40, "2026-01-18", .yearly, from: card), cancelled], accounts: [barclays, card])
        #expect(items.allSatisfy { $0.kind != .bills([]) && calendar.text($0.sendAt) != "2026-01-16" })
    }

    @Test func nothingIsSentWithoutACurrentAccountsBalance() throws {
        let pot = Account(name: "Pot", kind: .savings)
        pot.setBalance(100, on: try calendar.noon("2026-01-01"), isAfterPayments: false)
        let payments = [try payment("Rent", 800, "2026-01-22")]
        #expect(try nudges(payments, accounts: [Account(name: "Monzo"), pot]).isEmpty)
    }

    // MARK: Words

    @Test func amountsShowOnlyWhenTurnedOn() throws {
        let job = Income(name: "Job", amount: 777, paydayOfMonth: 27, isMainPay: true)
        let items = try nudges([payment("Rent", 888, "2026-01-22")], incomes: [job])
        let hidden = items.map { $0.title + $0.body(showsAmounts: false, currency: .pound) }.joined()
        #expect(!hidden.contains("888") && !hidden.contains("777") && !hidden.contains("£"))
        let shown = items.map { $0.body(showsAmounts: true, currency: .pound) }.joined()
        #expect(shown.contains("888") && shown.contains("777"))
        let profile = Profile(name: "Sam", country: .unitedKingdom, currency: .pound)
        #expect(!profile.nudgesShowAmounts)
    }

    @Test func aBillsNotificationNamesTheAccountAndDay() throws {
        let one = try nudges([payment("Rent", 800, "2026-01-22")])[0].body(showsAmounts: false, currency: .pound)
        #expect(one == "Rent leaves Barclays on Thursday. Is there enough in there?")
        let payments = try ["Gym", "Rent", "Water"].map { try payment($0, 10, "2026-01-22") }
        let several = try nudges(payments)[0].body(showsAmounts: false, currency: .pound)
        #expect(several.contains("1 more leave Barclays on Thursday."))
    }

    // MARK: Other reminders

    @Test func paymentRemindersMakeRoomForNudges() throws {
        let weekly = try (1...3).map { try payment("Bill", 5, "2026-01-0\($0)", .weekly) }
        weekly.forEach { $0.hasReminder = true }
        let noon = try calendar.noon("2026-01-14")
        #expect(PaymentReminders(payments: weekly, limit: 60, from: noon, calendar: calendar).items.count == 60)
    }

    // MARK: Helpers

    private func nudges(
        _ payments: [Payment] = [], incomes: [Income] = [], accounts: [Account]? = nil, sent: [String] = [],
        updated: String = "2026-01-10", from now: Date? = nil
    ) throws -> [BalanceNudges.Item] {
        barclays.setBalance(1000, on: try calendar.noon(updated), isAfterPayments: false)
        return BalanceNudges(
            accounts: accounts ?? [barclays], incomes: incomes, payments: payments,
            sent: try sent.map { try calendar.day($0).addingTimeInterval(18 * 3600) },
            from: try now ?? calendar.noon("2026-01-14"), calendar: calendar
        ).items
    }

    private func bill(_ name: String, _ cost: Decimal, _ day: String) throws -> BalanceNudges.Bill {
        BalanceNudges.Bill(name: name, cost: cost, accountName: "Barclays", dueDate: try calendar.day(day))
    }

    private func payment(
        _ name: String, _ amount: Decimal, _ day: String, _ frequency: PaymentFrequency = .monthly, from account: Account? = nil
    ) throws -> Payment {
        let payment = Payment(
            name: name, amount: amount, frequency: frequency, paymentDate: try calendar.day(day),
            type: .bill, category: .other
        )
        payment.paidFrom = account
        return payment
    }
}
