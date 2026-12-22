import Foundation
import Testing
@testable import Spendz

@MainActor
struct WhatsLeftTests {
    @Test func subtractsTheMonthlyCostFromIncome() {
        let totals = PaymentTotals(payments: [payment(50, .monthly), payment(120, .yearly)])
        #expect(WhatsLeft(monthlyIncome: 2000, totals: totals).monthly == 1940)
    }

    @Test func keepsTheWholeIncomeWithoutPayments() {
        #expect(WhatsLeft(monthlyIncome: 2000, totals: PaymentTotals(payments: [])).monthly == 2000)
    }

    @Test func goesBelowZeroWhenCostsAreHigher() {
        let totals = PaymentTotals(payments: [payment(150, .monthly)])
        #expect(WhatsLeft(monthlyIncome: 100, totals: totals).monthly == -50)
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
