import Foundation
import Testing
@testable import Spendz

/// The figures behind the Insights tabs.
@MainActor
struct InsightsTests {
    private let calendar = Calendar.london

    @Test func biggestPaymentsGoByYearlyCostToTheUser() {
        let shared = payment("Rent", 100, .monthly)
        shared.ownShare = 40
        let cancelled = payment("Old", 5000, .monthly)
        cancelled.cancelledAt = .now
        let items = BiggestPayments(payments: [
            payment("Insurance", 500, .yearly),
            payment("Phone", 10, .monthly),
            payment("Gym", 10, .weekly),
            shared,
            cancelled,
        ], limit: 3, on: .now).items
        #expect(items.map(\.payment.name) == ["Gym", "Insurance", "Rent"])
        #expect(items.map(\.yearlyCost) == [520, 500, 480])
    }

    @Test func priceRisesCompareWithTheFirstPrice() {
        let twice = payment("Twice", 10, .monthly)
        twice.changePrice(to: 15, frequency: .monthly, on: Date(timeIntervalSince1970: 1_700_000_000))
        twice.changePrice(to: 12, frequency: .monthly, on: Date(timeIntervalSince1970: 1_710_000_000))
        let fell = payment("Fell", 10, .monthly)
        fell.changePrice(to: 8, frequency: .monthly)
        let cancelled = payment("Cancelled", 10, .monthly)
        cancelled.changePrice(to: 20, frequency: .monthly)
        cancelled.cancelledAt = .now

        let rises = PriceRises(payments: [twice, fell, cancelled, payment("Same", 10, .monthly)], on: .now)
        #expect(rises.items.map(\.payment.name) == ["Twice"])
        #expect(rises.items.first?.firstPrice.oldAmount == 10)
        #expect(rises.yearlyTotal == 24)
    }

    @Test func priceRisesCompareDifferentFrequenciesOverAYear() {
        let dearer = payment("Dearer", 10, .monthly)
        dearer.changePrice(to: 150, frequency: .yearly)
        // A higher amount, but less over a year.
        let cheaper = payment("Cheaper", 10, .monthly)
        cheaper.changePrice(to: 100, frequency: .yearly)
        let rises = PriceRises(payments: [dearer, cheaper], on: .now)
        #expect(rises.items.map(\.payment.name) == ["Dearer"])
        #expect(rises.yearlyTotal == 30)
    }

    @Test func aSharedPaymentCountsTheUsersPartOfTheRise() {
        let shared = payment("Rent", 100, .monthly)
        shared.changePrice(to: 120, frequency: .monthly)
        shared.ownShare = 30
        // A quarter of 240 a year.
        #expect(PriceRises(payments: [shared], on: .now).yearlyTotal == 60)
    }

    @Test func splitsEssentialsFromSubscriptions() {
        let toGoal = payment("Holiday pot", 50, .monthly, .standingOrder, .finance)
        SavingsGoal(name: "Holiday", target: 600, plan: .monthly(50)).fundedBy = toGoal
        let payments = [
            payment("Rent", 100, .monthly, .standingOrder, .housing),
            payment("SIM", 20, .monthly, .subscription, .phoneAndInternet),
            payment("Films", 30, .monthly, .subscription, .entertainment),
            payment("Gym", 0, .monthly, .directDebit, .health),
            toGoal,
        ]
        let items = SpendingSplit(payments: payments, on: .now).items
        #expect(items.map(\.part) == [.essentials, .subscriptions, .other])
        #expect(items.map(\.monthlyCost) == [120, 30, 50])
        #expect(items.map(\.share) == [0.6, 0.15, 0.25])
        #expect(items.reduce(0) { $0 + $1.monthlyCost } == PaymentTotals(payments: payments, on: .now).monthlyCost)
    }

    @Test func oneOffMoneyAddsUpByTagWithinTheYear() throws {
        let oneOff = OneOffIncome(incomes: [
            Income(name: "Job", amount: 2000),
            Income(name: "Aunt", amount: 50, tag: .gift, receivedOn: try calendar.day("2026-01-01")),
            Income(name: "Gran", amount: 30, tag: .gift, receivedOn: try calendar.day("2026-12-31")),
            Income(name: "Bonus", amount: 500, tag: .work, receivedOn: try calendar.day("2026-06-10")),
            Income(name: "Last year", amount: 900, tag: .gift, receivedOn: try calendar.day("2025-12-31")),
        ], inYearOf: try calendar.day("2026-07-01"), calendar: calendar)
        #expect(oneOff.items.map(\.tag) == [.work, .gift])
        #expect(oneOff.items.map(\.amount) == [500, 80])
        #expect(oneOff.total == 580)
    }

    private func payment(
        _ name: String, _ amount: Decimal, _ frequency: PaymentFrequency,
        _ type: PaymentType = .subscription, _ category: PaymentCategory = .other
    ) -> Payment {
        Payment(
            name: name, amount: amount, frequency: frequency, paymentDate: .now, type: type, category: category
        )
    }
}
