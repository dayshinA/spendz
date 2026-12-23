import Foundation
import SwiftData
import Testing
@testable import Spendz

/// Cancelled payments and those with an end date. Today is 14 January 2026, a Wednesday, unless a test says otherwise.
@MainActor
struct StoppedPaymentsTests {
    private let calendar = Calendar.london

    @Test func anEndDateIsTheLastActiveDay() throws {
        let payment = try payment(ends: "2026-01-14")
        #expect(try payment.isActive(on: noon("2026-01-13"), calendar: calendar))
        #expect(try payment.isActive(on: noon("2026-01-14"), calendar: calendar))
        #expect(try !payment.isActive(on: noon("2026-01-15"), calendar: calendar))
    }

    @Test func aCancelledPaymentIsNotActiveFromThatDay() throws {
        #expect(try !payment(cancelled: "2026-01-14").isActive(on: noon("2026-01-14"), calendar: calendar))
    }

    @Test func leaveTheTotalsCategoriesAndFlags() throws {
        let today = try noon("2026-01-14")
        let payments = try [
            payment(amount: 1),
            payment(amount: 10, cancelled: "2026-01-10", isCancelSoon: true),
            payment(amount: 100, ends: "2026-01-13", isCancelSoon: true),
        ]
        let totals = PaymentTotals(payments: payments, on: today, calendar: calendar)
        #expect(totals.count == 1)
        #expect(totals.monthlyCost == 1)
        #expect(CategoryBreakdown(payments: payments, on: today, calendar: calendar).items.map(\.monthlyCost) == [1])
        #expect(FlaggedPayments(payments: payments, on: today, calendar: calendar).payments.isEmpty)
    }

    @Test func leaveUpcomingPayments() throws {
        let payments = try [
            payment("Kept", due: "2026-01-01", .weekly),
            payment("Cancelled today", due: "2026-01-14", cancelled: "2026-01-14"),
            payment("Ended", due: "2025-01-20", ends: "2026-01-13"),
            payment("Ending", due: "2026-01-01", .weekly, ends: "2026-01-22"),
        ]
        let items = UpcomingPayments(
            payments: payments, in: .month, from: try noon("2026-01-14"), calendar: calendar
        ).items
        #expect(items.filter { $0.payment.name == "Kept" }.map { calendar.text($0.date) }
            == ["2026-01-15", "2026-01-22", "2026-01-29"])
        // The end date itself still counts.
        #expect(items.filter { $0.payment.name == "Ending" }.map { calendar.text($0.date) }
            == ["2026-01-15", "2026-01-22"])
        #expect(items.count == 5)
    }

    @Test func leftUntilPaydayKeepsWhatWasPaidBeforeStopping() throws {
        let payments = try [
            payment(amount: 1, due: "2026-01-05", cancelled: "2026-01-10"),
            payment(amount: 10, due: "2026-01-12", cancelled: "2026-01-10"),
            payment(amount: 100, due: "2026-01-20", ends: "2026-01-19"),
        ]
        let left = LeftUntilPayday(
            income: Income(amount: 1000, paydayOfMonth: 28), payments: payments,
            from: try noon("2026-01-14"), calendar: calendar
        )
        #expect(left?.amount == 999)
    }

    @Test func aCancelledPaymentNoLongerFundsItsGoal() throws {
        let standingOrder = try payment(amount: 100, cancelled: "2026-01-10")
        let goal = SavingsGoal(name: "Holiday", target: 600, plan: .monthly(100))
        goal.fundedBy = standingOrder
        let result = try #require(AbleToSave(
            monthlyIncome: 1000, everydaySpending: nil, payments: [standingOrder], goals: [goal],
            from: noon("2026-01-14"), calendar: calendar
        ))
        #expect(result.monthly == 1000)
        #expect(result.alreadyFunded == 0)
        #expect(result.goalsNeed == 100)
    }

    @Test func aCancelledPaymentHasNoReminders() throws {
        let payment = try payment(due: "2026-01-20", cancelled: "2026-01-10", ends: "2026-06-01")
        payment.trialEndDate = try calendar.day("2026-01-20")
        #expect(try reminders(payment).isEmpty)
    }

    @Test func remindsAWeekBeforeTheEndAndNeverAfterIt() throws {
        let items = try reminders(payment(due: "2026-01-20", ends: "2026-03-10"))
        #expect(items.map(\.kind) == [.payment, .payment, .end])
        #expect(items.map { calendar.text($0.dueDate) } == ["2026-01-20", "2026-02-20", "2026-03-10"])
        #expect(calendar.text(try #require(items.last).remindAt) == "2026-03-03")
        #expect(try reminders(payment(due: "2025-01-20", ends: "2026-01-13")).isEmpty)
    }

    @Test(arguments: [
        // Due on the 5th of each month. A payment on the day of the cancellation still left.
        ("2025-11-04", nil, Decimal(30)),
        ("2025-11-05", nil, 20),
        ("2026-01-14", nil, 0),
        // Nothing more would have been paid after the contract ended.
        ("2025-11-04", "2025-12-05", 20),
    ] as [(String, String?, Decimal)])
    func addsUpWhatCancellingSaved(cancelled: String, ends: String?, expected: Decimal) throws {
        let payment = try payment(amount: 10, due: "2025-01-05", cancelled: cancelled, ends: ends)
        #expect(try saved([payment], on: "2026-01-14") == expected)
    }

    @Test func savingGrowsOnThePaymentDay() throws {
        let payment = try payment(amount: 10, due: "2025-01-05", cancelled: "2025-12-20")
        #expect(try saved([payment], on: "2026-01-04") == 0)
        #expect(try saved([payment], on: "2026-01-05") == 10)
    }

    @Test func onlyCancelledPaymentsSaveMoney() throws {
        let payments = try [
            payment(amount: 1, due: "2025-01-05"),
            payment(amount: 10, due: "2025-01-05", ends: "2025-10-05"),
            payment(amount: 100, due: "2025-01-05", cancelled: "2025-12-20"),
        ]
        #expect(try saved(payments, on: "2026-01-14") == 100)
        #expect(try saved([], on: "2026-01-14") == 0)
    }

    @Test func nextDateIsNilOnceThereAreNoneLeft() throws {
        let schedule = try payment(due: "2025-01-20", ends: "2026-02-19").schedule(calendar: calendar)
        #expect(try schedule.nextDate(from: noon("2026-01-14")).map(calendar.text) == "2026-01-20")
        #expect(try schedule.nextDate(from: noon("2026-01-21")) == nil)
    }

    @Test func bothDatesAreSaved() throws {
        let container = try ModelContainer(
            for: Schema(SpendzStore.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let payment = try payment(cancelled: "2026-01-10", ends: "2026-06-01")
        container.mainContext.insert(payment)
        try container.mainContext.save()
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<Payment>()).first)
        #expect(saved.cancelledAt == payment.cancelledAt)
        #expect(saved.endDate == payment.endDate)
    }

    private func noon(_ day: String) throws -> Date {
        try calendar.day(day).addingTimeInterval(12 * 3600)
    }

    private func saved(_ payments: [Payment], on day: String) throws -> Decimal {
        CancelledSavings(payments: payments, on: try noon(day), calendar: calendar).amount
    }

    private func reminders(_ payment: Payment) throws -> [PaymentReminders.Item] {
        PaymentReminders(payments: [payment], from: try noon("2026-01-14"), calendar: calendar).items
    }

    /// Dates get a time of day, as the form saves one.
    private func payment(
        _ name: String = "Gym", amount: Decimal = 10, due: String = "2025-01-20",
        _ frequency: PaymentFrequency = .monthly, cancelled: String? = nil, ends: String? = nil,
        isCancelSoon: Bool = false
    ) throws -> Payment {
        let payment = Payment(
            name: name, amount: amount, frequency: frequency,
            paymentDate: try calendar.day(due).addingTimeInterval(15 * 3600),
            type: .subscription, category: .health, isCancelSoon: isCancelSoon,
            endDate: try ends.map { try calendar.day($0).addingTimeInterval(9 * 3600) },
            hasReminder: true
        )
        payment.cancelledAt = try cancelled.map { try calendar.day($0).addingTimeInterval(18 * 3600) }
        return payment
    }
}
