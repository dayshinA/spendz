import Foundation
import SwiftData
import Testing
@testable import Spendz

@MainActor
struct PriceHistoryTests {
    private let firstChange = Date(timeIntervalSince1970: 1_800_000_000)
    private let secondChange = Date(timeIntervalSince1970: 1_810_000_000)

    @Test func changingTheAmountKeepsTheOldPriceAndDate() throws {
        let payment = payment()
        payment.changePrice(to: 12, frequency: .monthly, on: firstChange)

        #expect(payment.amount == 12)
        let change = try #require(payment.priceHistory.first)
        #expect(payment.priceHistory.count == 1)
        #expect(change.oldAmount == 10)
        #expect(change.oldFrequency == .monthly)
        #expect(change.changedAt == firstChange)
    }

    @Test func keepingTheAmountAddsNothing() {
        let payment = payment()
        payment.changePrice(to: 10, frequency: .monthly, on: firstChange)
        #expect(payment.priceHistory.isEmpty)
    }

    @Test func changingOnlyTheFrequencyAddsNothing() {
        let payment = payment()
        payment.changePrice(to: 10, frequency: .yearly, on: firstChange)
        #expect(payment.frequency == .yearly)
        #expect(payment.priceHistory.isEmpty)
    }

    @Test func changingBothKeepsTheOldFrequencyWithTheOldAmount() throws {
        let payment = payment()
        payment.changePrice(to: 100, frequency: .yearly, on: firstChange)

        #expect(payment.frequency == .yearly)
        let change = try #require(payment.priceHistory.first)
        #expect(change.oldAmount == 10)
        #expect(change.oldFrequency == .monthly)
    }

    @Test func listsTheNewestChangeFirst() {
        let payment = payment()
        payment.changePrice(to: 12, frequency: .monthly, on: firstChange)
        payment.changePrice(to: 15, frequency: .monthly, on: secondChange)
        #expect(payment.priceHistory.map(\.oldAmount) == [12, 10])
    }

    @Test func historyIsSavedAndDeletedWithItsPayment() throws {
        let container = try ModelContainer(
            for: Payment.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let payment = payment()
        container.mainContext.insert(payment)
        payment.changePrice(to: 12, frequency: .monthly, on: firstChange)
        try container.mainContext.save()

        // A second context reads from the store, not from the object just inserted.
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<Payment>()).first)
        #expect(saved.priceHistory.map(\.oldAmount) == [10])
        #expect(saved.priceHistory.map(\.changedAt) == [firstChange])

        container.mainContext.delete(payment)
        try container.mainContext.save()
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<PriceChange>()) == 0)
    }

    private func payment() -> Payment {
        Payment(
            name: "Music",
            amount: 10,
            frequency: .monthly,
            paymentDate: .now,
            type: .subscription,
            category: .entertainment
        )
    }
}
