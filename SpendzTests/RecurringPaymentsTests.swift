import Foundation
import Testing
@testable import Spendz

@MainActor
struct RecurringPaymentsTests {
    private let calendar = Calendar.london

    @Test func findsAMonthlyPaymentAndFillsInItsDetails() throws {
        let item = try #require(try find([
            ("2026-01-15", "NETFLIX.COM 8665797172", 9.99),
            ("2026-02-16", "NETFLIX.COM 8665790000", 9.99),
            ("2026-03-15", "NETFLIX.COM 8665791111", 9.99),
        ]).first)
        #expect(item.name == "Netflix")
        #expect(item.frequency == .monthly)
        #expect(item.category == .entertainment)
        #expect(item.type == .subscription)
        #expect(item.cancelURL != nil)
        #expect(item.isSelected)
    }

    @Test(arguments: [
        (["2026-03-02", "2026-03-09", "2026-03-16"], PaymentFrequency.weekly),
        (["2026-03-02", "2026-03-16", "2026-03-30"], .fortnightly),
        (["2026-01-31", "2026-02-28", "2026-03-31"], .monthly),
        (["2025-09-01", "2025-12-01", "2026-03-02"], .quarterly),
        (["2024-03-01", "2025-03-03", "2026-03-02"], .yearly),
    ])
    func recognisesEveryFrequency(days: [String], frequency: PaymentFrequency) throws {
        let items = try find(days.map { ($0, "ACME", 10) })
        #expect(items.map(\.frequency) == [frequency])
    }

    @Test func usesTheLatestPriceAndTheUsualDay() throws {
        let item = try #require(try find([
            ("2026-01-31", "ACME POWER", 80), ("2026-02-28", "ACME POWER", 80),
            ("2026-03-31", "ACME POWER", 90), ("2026-04-30", "ACME POWER", 90),
        ]).first)
        #expect(item.amount == 90)
        // Not the 30th, which was only April's last day.
        #expect(item.paymentDate.map(calendar.text) == "2026-03-31")
    }

    @Test func leavesOutShoppingAndMoneyIn() throws {
        let items = try find([
            ("2026-03-02", "CORNER SHOP", 12.40), ("2026-03-09", "CORNER SHOP", 31.15),
            ("2026-03-16", "CORNER SHOP", 8.02), ("2026-03-23", "CORNER SHOP", 22.75),
            ("2026-01-28", "WAGES", -1500), ("2026-02-28", "WAGES", -1500), ("2026-03-28", "WAGES", -1500),
            ("2026-02-03", "CAFE", 4), ("2026-02-05", "CAFE", 6), ("2026-03-03", "CAFE", 4),
        ])
        #expect(items.isEmpty)
    }

    @Test func leavesOutAPaymentThatStopped() throws {
        let items = try find([
            ("2025-10-01", "OLD GYM", 20), ("2025-11-01", "OLD GYM", 20), ("2025-12-01", "OLD GYM", 20),
            ("2026-03-20", "CAFE", 4),
        ])
        #expect(items.isEmpty)
    }

    @Test func separatesTwoSubscriptionsFromOneCompany() throws {
        let items = try find([
            ("2026-01-05", "APPLE.COM/BILL", 2.99), ("2026-01-20", "APPLE.COM/BILL", 8.99),
            ("2026-02-05", "APPLE.COM/BILL", 2.99), ("2026-02-20", "APPLE.COM/BILL", 8.99),
            ("2026-03-05", "APPLE.COM/BILL", 2.99), ("2026-03-20", "APPLE.COM/BILL", 8.99),
        ])
        #expect(items.map(\.frequency) == [.monthly, .monthly])
        #expect(Set(items.map(\.amount)) == [Decimal(string: "2.99"), Decimal(string: "8.99")])
    }

    @Test func seenTwiceStartsUnticked() throws {
        let items = try find([
            ("2026-02-01", "ACME FILMS", 10), ("2026-03-01", "ACME FILMS", 10),
            ("2026-02-03", "CAFE", 4), ("2026-03-03", "CAFE", 19),
        ])
        #expect(items.map(\.name) == ["Acme Films"])
        #expect(items.first?.isSelected == false)
    }

    @Test func marksPaymentsAlreadyInSpendz() throws {
        let days = ["2026-01-10", "2026-02-10", "2026-03-10"]
        let rows = days.map { ($0, "NETFLIX.COM", Decimal(12)) } + days.map { ($0, "LANDLORD", Decimal(700)) }
            + days.map { ($0, "ACME GYM", Decimal(20)) }
        let existing = [
            Payment(
                name: "netflix", amount: 9, frequency: .monthly, paymentDate: .now, type: .subscription, category: .other
            ),
            // Named differently, but the same amount on the same day.
            Payment(
                name: "Flat", amount: 700, frequency: .monthly, paymentDate: try calendar.day("2025-06-10"),
                type: .bill, category: .housing
            ),
        ]
        let items = try find(rows, existing: existing)
        #expect(items.filter(\.isAlreadyAdded).map(\.name) == ["Landlord", "Netflix"])
        #expect(items.filter(\.isSelected).map(\.name) == ["Acme Gym"])
    }

    @Test(arguments: [
        ("DD THAMES WATER REF 12345678", "Thames Water", PaymentCategory.utilities),
        ("PAYPAL *SPOTIFY P1A2B3", "Spotify", .entertainment),
        ("CARD PAYMENT TO O2 UK", "O2", .phoneAndInternet),
        ("BUY NOW PAY LATER", "Buy Now Pay Later", .other),
        ("12345678", "12345678", .other),
    ])
    func namesCompanies(text: String, name: String, category: PaymentCategory) throws {
        let item = try #require(try find(["2026-01-10", "2026-02-10", "2026-03-10"].map { ($0, text, 10) }).first)
        #expect(item.name == name)
        #expect(item.category == category)
    }

    @Test func aStatementGoesFromFileToPayment() throws {
        let statement = try StatementFinder.statement(in: [.text("""
            Date,Type,Description,Money out,Money in
            15/01/2026,DD,ACME INSURANCE,32.50,
            16/02/2026,DD,ACME INSURANCE,32.50,
            16/03/2026,DD,ACME INSURANCE,32.50,
            20/03/2026,CARD,CAFE,4.00,
            """)], country: .unitedKingdom, calendar: calendar)
        let item = try #require(
            RecurringPayments(transactions: statement.transactions, existing: [], calendar: calendar).items.first
        )
        let payment = try #require(item.makePayment())
        #expect(payment.name == "Acme Insurance")
        #expect(payment.amount == Decimal(string: "32.5"))
        #expect(payment.type == .directDebit)
        #expect(calendar.text(payment.paymentDate) == "2026-03-16")
    }

    private func find(_ rows: [(String, String, Decimal)], existing: [Payment] = []) throws -> [FoundPayment] {
        let transactions = try rows.map {
            Statement.Transaction(date: try calendar.day($0.0), description: $0.1, amountOut: $0.2, type: nil)
        }
        return RecurringPayments(transactions: transactions, existing: existing, calendar: calendar).items
    }
}
