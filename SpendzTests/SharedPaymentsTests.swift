import Foundation
import SwiftData
import Testing
@testable import Spendz

/// Payments split with someone, where only the user's share counts. Today is 14 January 2026, a Wednesday.
@MainActor
struct SharedPaymentsTests {
    private let calendar = Calendar.london

    @Test func theTotalsCountTheShare() throws {
        let totals = PaymentTotals(
            payments: [try payment(1000, share: 400), try payment(12, share: 3, .weekly)],
            on: try noon("2026-01-14"), calendar: calendar
        )
        #expect(totals.count == 2)
        #expect(totals.monthlyCost == 413)
        #expect(totals.yearlyCost == 4956)
    }

    @Test func upcomingPaymentsCountTheShareEachTime() throws {
        // The weekly one leaves on 20 and 27 January, and the monthly one on 20 January.
        let upcoming = UpcomingPayments(
            payments: [try payment(1000, share: 400), try payment(12, share: 3, .weekly)],
            in: .month, from: try noon("2026-01-14"), calendar: calendar
        )
        #expect(upcoming.items.count == 3)
        #expect(upcoming.total == 406)
    }

    @Test func theCategoryBreakdownCountsTheShareAndAddsUpToTheTotal() throws {
        let today = try noon("2026-01-14")
        let payments = try [
            payment(1000, share: 400, category: .housing),
            payment(50, category: .housing),
            payment(600, category: .insurance),
        ]
        let items = CategoryBreakdown(payments: payments, on: today, calendar: calendar).items
        // The full 1000 would have put housing first.
        #expect(items.map(\.category) == [.insurance, .housing])
        #expect(items.map(\.monthlyCost) == [600, 450])
        #expect(PaymentTotals(payments: payments, on: today, calendar: calendar).monthlyCost == 1050)
    }

    @Test func aPaymentThatIsNotSharedStaysTheSame() throws {
        let today = try noon("2026-01-14")
        let payments = [try payment(100)]
        #expect(PaymentTotals(payments: payments, on: today, calendar: calendar).monthlyCost == 100)
        #expect(UpcomingPayments(payments: payments, in: .month, from: today, calendar: calendar).total == 100)
        #expect(CategoryBreakdown(payments: payments, on: today, calendar: calendar).items.map(\.monthlyCost) == [100])
    }

    @Test func leftUntilPaydayTakesOffTheShare() throws {
        let left = LeftUntilPayday(
            income: Income(amount: 1000, paydayOfMonth: 28), payments: [try payment(100, share: 40)],
            from: try noon("2026-01-14"), calendar: calendar
        )
        #expect(left?.amount == 960)
    }

    @Test func cancellingSavesTheShare() throws {
        let today = try noon("2026-01-14")
        let payment = try payment(100, share: 40)
        payment.isCancelSoon = true
        #expect(FlaggedPayments(payments: [payment], on: today, calendar: calendar).saving.monthlyCost == 40)

        // The payments on 20 November and 20 December no longer left.
        payment.cancelledAt = try calendar.day("2025-11-01")
        #expect(CancelledSavings(payments: [payment], on: today, calendar: calendar).amount == 80)
    }

    @Test func aLinkedPaymentFundsItsGoalWithTheShare() throws {
        let payment = try payment(100, share: 40)
        let goal = SavingsGoal(name: "Holiday", target: 600, plan: .monthly(100))
        goal.fundedBy = payment
        let result = try #require(AbleToSave(
            monthlyIncome: 1000, everydaySpending: nil, payments: [payment], goals: [goal],
            from: noon("2026-01-14"), calendar: calendar
        ))
        #expect(result.monthly == 960)
        #expect(result.alreadyFunded == 40)
        #expect(result.goalsNeed == 60)
    }

    @Test func aReminderHasTheFullAmountAndTheShare() throws {
        let shared = try payment(100, share: 40)
        shared.hasReminder = true
        let reminders = PaymentReminders(payments: [shared], from: try noon("2026-01-14"), calendar: calendar)
        let item = try #require(reminders.items.first)
        #expect(item.amount == 100)
        #expect(item.ownShare == 40)
    }

    @Test func theFullAmountAndTheShareAreSaved() throws {
        let container = try ModelContainer(
            for: Schema(SpendzStore.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.insert(try payment(100, share: 40))
        try container.mainContext.save()

        // A second context reads from the store, not from the object just inserted.
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<Payment>()).first)
        #expect(saved.amount == 100)
        #expect(saved.ownShare == 40)
        #expect(saved.priceHistory.isEmpty)
    }

    private func noon(_ day: String) throws -> Date {
        try calendar.day(day).addingTimeInterval(12 * 3600)
    }

    /// First due on 20 January 2025 when monthly, or 6 January 2026 when weekly.
    private func payment(
        _ amount: Decimal, share: Decimal? = nil, _ frequency: PaymentFrequency = .monthly,
        category: PaymentCategory = .housing
    ) throws -> Payment {
        Payment(
            name: "Rent", amount: amount, ownShare: share, frequency: frequency,
            paymentDate: try calendar.day(frequency == .weekly ? "2026-01-06" : "2025-01-20"),
            type: .bill, category: category
        )
    }
}
