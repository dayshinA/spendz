import Foundation
import Testing
@testable import Spendz

@MainActor
struct PaymentRemindersTests {
    private let calendar = Calendar.london

    @Test func remindsAtNineTwoDaysBeforeEachPayment() throws {
        let items = try reminders([payment(due: "2026-01-10")]).items
        #expect(items.prefix(3).map { calendar.text($0.remindAt) } == ["2026-01-08", "2026-02-08", "2026-03-08"])
        #expect(items.prefix(3).map { calendar.text($0.dueDate) } == ["2026-01-10", "2026-02-10", "2026-03-10"])
        // The clocks go forward on 29 March 2026, and the reminder stays at nine.
        #expect(items.allSatisfy { calendar.component(.hour, from: $0.remindAt) == 9 })
        #expect(items.allSatisfy { $0.kind == .payment })
    }

    @Test func skipsPaymentsWithoutAReminder() throws {
        #expect(try reminders([payment(due: "2026-01-10", hasReminder: false)]).items.isEmpty)
    }

    @Test func skipsAReminderWhoseTimeHasPassed() throws {
        let payment = try payment(due: "2026-01-10")
        let nine = try calendar.day("2026-01-08").addingTimeInterval(9 * 3600)

        let before = PaymentReminders(payments: [payment], from: nine.addingTimeInterval(-1), calendar: calendar)
        #expect(before.items.first?.remindAt == nine)
        let after = PaymentReminders(payments: [payment], from: nine, calendar: calendar)
        #expect(try calendar.text(#require(after.items.first).dueDate) == "2026-02-10")
    }

    @Test func remindsBeforeATrialEnds() throws {
        let items = try reminders([payment(due: "2026-01-20", trialEnds: "2026-01-15")]).items
        let first = try #require(items.first)
        #expect(first.kind == .trialEnd)
        #expect(calendar.text(first.remindAt) == "2026-01-13")
        #expect(items.filter { $0.kind == .trialEnd }.count == 1)
        #expect(items.dropFirst().first?.kind == .payment)
    }

    @Test func aPaymentOnTheDayItsTrialEndsHasOneReminder() throws {
        let items = try reminders([payment(due: "2026-01-15", trialEnds: "2026-01-15")]).items
        #expect(items.filter { calendar.text($0.dueDate) == "2026-01-15" }.map(\.kind) == [.trialEnd])
    }

    @Test func alwaysReachesAYearlyPaymentsNextReminder() throws {
        // This year's reminder was on 30 December, so the next is almost a year away.
        let items = try reminders([payment(due: "2026-01-01", frequency: .yearly)]).items
        #expect(items.map { calendar.text($0.remindAt) } == ["2026-12-30"])
    }

    @Test func keepsTheSoonestWhenThereAreTooMany() throws {
        let weekly = try (1...3).map { try payment(due: "2026-01-0\($0 + 3)", frequency: .weekly) }
        let items = try reminders(weekly).items
        #expect(items.count == PaymentReminders.limit)
        #expect(items.map(\.remindAt) == items.map(\.remindAt).sorted())
        #expect(calendar.text(items[0].dueDate) == "2026-01-04")
    }

    @Test func aNewNameOrAmountKeepsTheIDButANewDateDoesNot() throws {
        let payment = try payment(due: "2026-01-10")
        let old = try #require(reminders([payment]).items.first)

        payment.name = "Films"
        payment.changePrice(to: 12, frequency: .monthly)
        let renamed = try #require(reminders([payment]).items.first)
        #expect(renamed.id == old.id)
        #expect(renamed != old)
        #expect(renamed.amount == 12)

        payment.paymentDate = try calendar.day("2026-01-11")
        #expect(try reminders([payment]).items.first?.id != old.id)
    }

    @Test func aDeletedPaymentHasNoReminders() throws {
        let kept = try payment(due: "2026-01-10")
        let deleted = try payment(due: "2026-01-12")
        #expect(try reminders([kept, deleted]).items.contains { $0.paymentID == deleted.id })
        #expect(try reminders([kept]).items.allSatisfy { $0.paymentID == kept.id })
    }

    /// Reminders worked out at noon on 1 January 2026.
    private func reminders(_ payments: [Payment]) throws -> PaymentReminders {
        let noon = try calendar.day("2026-01-01").addingTimeInterval(12 * 3600)
        return PaymentReminders(payments: payments, from: noon, calendar: calendar)
    }

    /// Dates get a time of day, as the form saves one.
    private func payment(
        due: String,
        frequency: PaymentFrequency = .monthly,
        trialEnds: String? = nil,
        hasReminder: Bool = true
    ) throws -> Payment {
        Payment(
            name: "Music",
            amount: 10,
            frequency: frequency,
            paymentDate: try calendar.day(due).addingTimeInterval(15 * 3600),
            type: .subscription,
            category: .entertainment,
            trialEndDate: try trialEnds.map { try calendar.day($0).addingTimeInterval(15 * 3600) },
            hasReminder: hasReminder
        )
    }
}
