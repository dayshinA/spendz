import Foundation
import Testing
@testable import Spendz

@MainActor
struct PaymentTotalsTests {
    @Test(arguments: zip(
        [PaymentFrequency.weekly, .fortnightly, .monthly, .quarterly, .yearly],
        [(monthly: Decimal(52), yearly: Decimal(624)), (26, 312), (12, 144), (4, 48), (1, 12)]
    ))
    func convertsEachFrequency(frequency: PaymentFrequency, expected: (monthly: Decimal, yearly: Decimal)) {
        let totals = PaymentTotals(payments: [payment(12, frequency)], on: .now)
        #expect(totals.count == 1)
        #expect(totals.monthlyCost == expected.monthly)
        #expect(totals.yearlyCost == expected.yearly)
    }

    @Test func addsPaymentsOfDifferentFrequencies() throws {
        let subscription = try #require(Decimal(string: "9.99"))
        let totals = PaymentTotals(payments: [
            payment(subscription, .monthly),
            payment(3, .weekly),
            payment(60, .yearly),
        ], on: .now)
        #expect(totals.count == 3)
        #expect(totals.monthlyCost == Decimal(string: "27.99"))
        #expect(totals.yearlyCost == Decimal(string: "335.88"))
    }

    @Test(arguments: PaymentFrequency.allCases)
    func aSingleAmountCostsTheSameAsItsPayment(frequency: PaymentFrequency) {
        let single = PaymentTotals(amount: 12, frequency: frequency)
        let totals = PaymentTotals(payments: [payment(12, frequency)], on: .now)
        #expect(single.count == 1)
        #expect(single.monthlyCost == totals.monthlyCost)
        #expect(single.yearlyCost == totals.yearlyCost)
    }

    @Test func emptyListCostsNothing() {
        let totals = PaymentTotals(payments: [], on: .now)
        #expect(totals.count == 0)
        #expect(totals.monthlyCost == 0)
        #expect(totals.yearlyCost == 0)
    }

    private func payment(_ amount: Decimal, _ frequency: PaymentFrequency) -> Payment {
        Payment(
            name: "Test",
            amount: amount,
            frequency: frequency,
            paymentDate: .now,
            type: .bill,
            category: .other
        )
    }
}
