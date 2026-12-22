import Foundation
import Testing
@testable import Spendz

@MainActor
struct WhatsLeftTests {
    @Test func subtractsTheMonthlyCostFromIncome() {
        let totals = PaymentTotals(payments: [payment(50, .monthly), payment(120, .yearly)], on: .now)
        #expect(WhatsLeft(monthlyIncome: 2000, totals: totals).monthly == 1940)
    }

    @Test func keepsTheWholeIncomeWithoutPayments() {
        #expect(WhatsLeft(monthlyIncome: 2000, totals: PaymentTotals(payments: [], on: .now)).monthly == 2000)
    }

    @Test func goesBelowZeroWhenCostsAreHigher() {
        let totals = PaymentTotals(payments: [payment(150, .monthly)], on: .now)
        #expect(WhatsLeft(monthlyIncome: 100, totals: totals).monthly == -50)
    }

    @Test(arguments: zip([Decimal(200), 100, 50, 0], [0.5, 1, 1, 1]))
    func committedShareStaysBetweenZeroAndOne(income: Decimal, expected: Double) {
        let totals = PaymentTotals(payments: [payment(100, .monthly)], on: .now)
        #expect(WhatsLeft(monthlyIncome: income, totals: totals).committedShare == expected)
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
