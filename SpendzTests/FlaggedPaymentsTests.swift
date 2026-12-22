import Foundation
import Testing
@testable import Spendz

@MainActor
struct FlaggedPaymentsTests {
    @Test func savesTheCostOfFlaggedPaymentsOnly() {
        let flagged = FlaggedPayments(payments: [
            payment("Rent", 800, .monthly),
            payment("Gym", 30, .monthly, isCancelSoon: true),
            payment("Magazine", 60, .yearly, trialEndDate: .now),
        ], on: .now)
        #expect(flagged.payments.map(\.name) == ["Gym", "Magazine"])
        #expect(flagged.saving.monthlyCost == 35)
        #expect(flagged.saving.yearlyCost == 420)
    }

    @Test func countsAPaymentWithBothFlagsOnce() {
        let flagged = FlaggedPayments(payments: [
            payment("Music", 11, .monthly, isCancelSoon: true, trialEndDate: .now)
        ], on: .now)
        #expect(flagged.payments.count == 1)
        #expect(flagged.saving.yearlyCost == 132)
    }

    @Test func savesNothingWithoutFlags() {
        let flagged = FlaggedPayments(payments: [payment("Rent", 800, .monthly)], on: .now)
        #expect(flagged.payments.isEmpty)
        #expect(flagged.saving.yearlyCost == 0)
    }

    private func payment(
        _ name: String, _ amount: Decimal, _ frequency: PaymentFrequency,
        isCancelSoon: Bool = false, trialEndDate: Date? = nil
    ) -> Payment {
        Payment(
            name: name,
            amount: amount,
            frequency: frequency,
            paymentDate: .now,
            type: .subscription,
            category: .other,
            isCancelSoon: isCancelSoon,
            trialEndDate: trialEndDate
        )
    }
}
