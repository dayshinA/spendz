import Foundation
import Testing
@testable import Spendz

@MainActor
struct CategoryBreakdownTests {
    @Test func addsUpEachCategoryHighestFirst() {
        let breakdown = CategoryBreakdown(payments: [
            payment(10, .monthly, .entertainment),
            payment(800, .monthly, .housing),
            payment(3, .weekly, .entertainment),
            payment(120, .yearly, .insurance),
        ], on: .now)
        #expect(breakdown.items.map(\.category) == [.housing, .entertainment, .insurance])
        #expect(breakdown.items.map(\.monthlyCost) == [800, 23, 10])
    }

    @Test func barsAddUpToTheMonthlyTotal() throws {
        // Every category and frequency, with amounts that don't divide evenly into months.
        let amount = try #require(Decimal(string: "9.99"))
        let payments = PaymentCategory.allCases.flatMap { category in
            PaymentFrequency.allCases.map { payment(amount, $0, category) }
        }
        let sum = CategoryBreakdown(payments: payments, on: .now).items.reduce(Decimal.zero) { $0 + $1.monthlyCost }
        let difference = abs(sum - PaymentTotals(payments: payments, on: .now).monthlyCost)
        // Dividing by 12 can round the last of a Decimal's 38 digits.
        #expect(difference < Decimal(sign: .plus, exponent: -20, significand: 1))
    }

    @Test func equalCostsKeepTheCategoryOrder() {
        let payments = PaymentCategory.allCases.reversed().map { payment(5, .monthly, $0) }
        #expect(CategoryBreakdown(payments: payments, on: .now).items.map(\.category) == PaymentCategory.allCases)
    }

    @Test func hasNoBarsWithoutPayments() {
        #expect(CategoryBreakdown(payments: [], on: .now).items.isEmpty)
    }

    private func payment(
        _ amount: Decimal, _ frequency: PaymentFrequency, _ category: PaymentCategory
    ) -> Payment {
        Payment(
            name: "Test",
            amount: amount,
            frequency: frequency,
            paymentDate: .now,
            type: .bill,
            category: category
        )
    }
}
