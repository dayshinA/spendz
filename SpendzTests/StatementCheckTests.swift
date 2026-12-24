import Foundation
import SwiftData
import Testing
@testable import Spendz

/// A made-up November statement from one account, compared with the saved payments. Today is 3 December 2026.
@MainActor
struct StatementCheckTests {
    private let calendar = Calendar.london
    private let account = Account(name: "Barclays")

    // MARK: - Prices

    @Test func findsANewPriceFromOneMonth() throws {
        let payment = try payment("Netflix", 9.99, due: "2026-08-10")
        let check = try check(["10/11/2026,NETFLIX.COM 866579,-12.99"], [payment])
        let price = try #require(check.newPrices.first)
        #expect(price.amount == Decimal(string: "12.99"))
        #expect(price.isLikely)
        #expect(check.found.isEmpty)
        #expect(check.missing.isEmpty)
        // Nothing changes until the user agrees.
        #expect(payment.amount == Decimal(string: "9.99"))
        #expect(payment.priceChanges.isEmpty)

        price.apply()
        #expect(payment.amount == Decimal(string: "12.99"))
        #expect(payment.priceHistory.map(\.oldAmount) == [Decimal(string: "9.99")])
        #expect(payment.priceHistory.map { calendar.text($0.changedAt) } == ["2026-11-10"])
    }

    @Test func anUnchangedPaymentIsFound() throws {
        // It left on the Monday after a weekend.
        let check = try check(["16/11/2026,ACME GYM LEEDS,-20.00"], [payment("Acme Gym", 20, due: "2026-08-14")])
        #expect(check.found.map(\.payment.name) == ["Acme Gym"])
        #expect(check.newPrices.isEmpty)
        #expect(check.missing.isEmpty)
        #expect(check.newNames.isEmpty)
    }

    @Test func thePriceChangedOnTheFirstDayItLeftAtThatPrice() throws {
        let check = try check(
            ["10/09/2026,ACME GYM,-20.00", "10/10/2026,ACME GYM,-25.00", "10/11/2026,ACME GYM,-25.00"],
            [payment("Acme Gym", 20, due: "2026-08-10")]
        )
        #expect(check.newPrices.map { calendar.text($0.since) } == ["2026-10-10"])
    }

    @Test func aSharedPaymentIsComparedByItsFullAmount() throws {
        let same = try payment("Acme Power", 80, share: 40, due: "2026-08-10")
        #expect(try check(["10/11/2026,ACME POWER,-80.00"], [same]).newPrices.isEmpty)

        let price = try #require(try check(["10/11/2026,ACME POWER,-100.00"], [same]).newPrices.first)
        #expect(price.amount == 100)
        #expect(price.ownShare == 50)
        price.apply()
        #expect(same.amount == 100)
        #expect(same.ownShare == 50)
    }

    @Test func sendingOnlyTheShareIsNotANewPrice() throws {
        let payment = try payment("Acme Power", 80, share: 40, due: "2026-08-10")
        #expect(try check(["10/11/2026,ACME POWER,-40.00"], [payment]).newPrices.isEmpty)
    }

    @Test func anOldStatementDoesNotBringBackAnOldPrice() throws {
        let payment = try payment("Netflix", 9.99, due: "2026-08-10")
        payment.changePrice(to: 12.99, frequency: .monthly, on: try calendar.day("2026-11-20"))
        #expect(try check(["10/11/2026,NETFLIX.COM,-9.99"], [payment]).newPrices.isEmpty)
    }

    @Test(arguments: [("2026-12-03", "-12.99", true), ("2027-03-03", "-12.99", false), ("2026-12-03", "-99.99", false)])
    func anOldStatementOrAVeryDifferentPriceStartsUnticked(today: String, amount: String, isLikely: Bool) throws {
        let check = try check(
            ["10/11/2026,NETFLIX.COM,\(amount)"], [payment("Netflix", 9.99, due: "2026-08-10")], today: today
        )
        #expect(check.newPrices.map(\.isLikely) == [isLikely])
    }

    @Test func twoPaymentsToOneCompanyKeepTheirOwnPrices() throws {
        let storage = try payment("iCloud+", 2.99, due: "2026-08-05", bankName: "APPLE")
        let music = try payment("Apple Music", 8.99, due: "2026-08-20", bankName: "APPLE")
        let check = try check(
            ["05/11/2026,APPLE.COM/BILL,-3.99", "20/11/2026,APPLE.COM/BILL,-8.99"], [music, storage]
        )
        #expect(check.newPrices.map(\.payment.name) == ["iCloud+"])
        #expect(check.found.map(\.payment.name) == ["Apple Music"])
    }

    @Test func shoppingAtTheSameCompanyIsNotANewPrice() throws {
        let check = try check(
            ["10/11/2026,ACME,-20.00", "11/11/2026,ACME,-7.50", "19/11/2026,ACME,-31.20"],
            [payment("Acme", 20, due: "2026-08-10")]
        )
        #expect(check.newPrices.isEmpty)
        #expect(check.found.count == 1)
    }

    @Test func aPaymentSavedWithItsNextDateIsStillCompared() throws {
        let check = try check(["10/11/2026,ACME GYM,-25.00"], [payment("Acme Gym", 20, due: "2026-12-10")])
        #expect(check.newPrices.map(\.amount) == [25])
    }

    // MARK: - Still charging

    @Test func findsACancelledPaymentStillCharging() throws {
        let gym = try payment("Acme Gym", 20, due: "2026-08-10", cancelled: "2026-10-15")
        let check = try check(["10/11/2026,ACME GYM,-20.00"], [gym])
        #expect(check.stillCharging.map { calendar.text($0.charge.date) } == ["2026-11-10"])
        #expect(check.stopped.isEmpty)
        #expect(gym.cancelledAt != nil)

        check.stillCharging.first?.apply(on: try calendar.day("2026-12-03"))
        #expect(gym.cancelledAt == nil)
    }

    @Test func aCancelledPaymentUnderAnotherNameIsFoundByItsAmountAndDay() throws {
        let gym = try payment("Gym", 23.49, due: "2026-08-10", cancelled: "2026-10-15")
        let check = try check(["11/11/2026,HARLANDS GRP,-23.49"], [gym])
        #expect(check.stillCharging.map(\.charge.name) == ["HARLANDS GRP"])
    }

    @Test func aLastPaymentDueBeforeCancellingIsNotStillCharging() throws {
        // Due on Saturday the 14th, cancelled the next day, and taken on Monday.
        let gym = try payment("Acme Gym", 20, due: "2026-08-14", cancelled: "2026-11-15")
        let check = try check(["16/11/2026,ACME GYM,-20.00"], [gym])
        #expect(check.stillCharging.isEmpty)
    }

    @Test func aCancelledPaymentThatStoppedIsListed() throws {
        let gym = try payment("Acme Gym", 20, due: "2026-08-10", cancelled: "2026-10-15")
        let check = try check([], [gym])
        #expect(check.stillCharging.isEmpty)
        #expect(check.missing.isEmpty)
        #expect(check.stopped.map(\.name) == ["Acme Gym"])
    }

    @Test func aPaymentPastItsEndDateCanStillBeCharging() throws {
        let loan = try payment("Acme Loan", 50, due: "2026-01-10", ends: "2026-10-10")
        let check = try check(["10/11/2026,ACME LOAN,-50.00"], [loan])
        #expect(check.stillCharging.count == 1)
        check.stillCharging.first?.apply(on: try calendar.day("2026-12-03"))
        #expect(loan.endDate == nil)
    }

    @Test func aNewPaymentIsMatchedBeforeTheCancelledOneItReplaced() throws {
        let old = try payment("Netflix", 9.99, due: "2026-01-10", cancelled: "2026-09-15")
        let new = try payment("Netflix", 12.99, due: "2026-10-10")
        let check = try check(["10/11/2026,NETFLIX.COM,-12.99"], [old, new])
        #expect(check.found.map(\.payment.id) == [new.id])
        #expect(check.stillCharging.isEmpty)
    }

    // MARK: - Didn't leave

    @Test func findsAPaymentThatDidNotLeave() throws {
        let check = try check([], [payment("Acme Insurance", 32, due: "2026-08-14")])
        #expect(check.missing.map { $0.dates.map(calendar.text) } == [["2026-11-14"]])
    }

    @Test(arguments: [
        // Before the statement, too near its end to know, not started yet, and yearly in another month.
        ("2026-08-31", PaymentFrequency.quarterly), ("2026-08-28", .monthly), ("2026-12-14", .monthly), ("2026-03-14", .yearly),
    ])
    func aPaymentOutsideTheStatementsDatesIsNotMissing(due: String, frequency: PaymentFrequency) throws {
        #expect(try check([], [payment("Acme Insurance", 32, due: due, frequency)]).missing.isEmpty)
    }

    @Test func aPaymentFromAnotherAccountIsNotMissing() throws {
        let other = try payment("Rent", 700, due: "2026-08-14")
        other.paidFrom = Account(name: "Monzo")
        let unknown = try payment("Water", 30, due: "2026-08-14")
        unknown.paidFrom = nil
        let result = try check([], [other, unknown])
        #expect(result.missing.isEmpty)
        #expect(result.withoutAccount.map(\.name) == ["Water"])
        // Without knowing the statement's account, nothing can be called missing.
        #expect(try check([], [payment("Gas", 40, due: "2026-08-14")], from: nil).missing.isEmpty)
    }

    @Test func aFreeTrialIsNotMissingBeforeItEnds() throws {
        let trial = try payment("Acme Films", 10, due: "2026-11-14")
        trial.trialEndDate = try calendar.day("2026-12-14")
        #expect(try check([], [trial]).missing.isEmpty)
    }

    @Test func aPaymentThatMovedToAnotherDayIsNotMissing() throws {
        let check = try check(["24/11/2026,ACME GYM,-20.00"], [payment("Acme Gym", 20, due: "2026-08-04")])
        #expect(check.missing.isEmpty)
        #expect(check.found.count == 1)
    }

    @Test func aMonthLeftOutBetweenTwoFilesIsNotMissing() throws {
        let files = ["09", "11"].map { month in
            StatementFile.text("""
                Date,Description,Amount
                01/\(month)/2026,CAFE,-4.10
                14/\(month)/2026,ACME INSURANCE,-32.00
                30/\(month)/2026,CAFE,-4.30
                """)
        }
        let statement = try StatementFinder.statement(in: files, country: .unitedKingdom, calendar: calendar)
        #expect(statement.periods.count == 2)
        let check = StatementCheck(
            statement: statement, payments: [try payment("Acme Insurance", 32, due: "2026-08-14")],
            account: account, on: try calendar.day("2026-12-03")
        )
        #expect(check.missing.isEmpty)
        #expect(check.found.count == 1)
    }

    // MARK: - Names

    @Test func aNamePickedOnceMatchesNextTime() throws {
        let broadband = try payment("Virgin Media", 40, due: "2026-08-14")
        let rows = ["16/11/2026,VIRGIN MED PYMTS 0012345,-44.00"]
        let before = try check(rows, [broadband])
        #expect(before.missing.count == 1)
        #expect(before.unmatched.map(\.name).contains("VIRGIN MED PYMTS"))

        let picked = try check(rows, [broadband], names: [broadband.id: "VIRGIN MED PYMTS"])
        #expect(picked.missing.isEmpty)
        #expect(picked.newPrices.map(\.amount) == [44])
        #expect(picked.newNames.count == 1)
        #expect(broadband.bankName == nil)
        picked.newNames.first?.apply()

        // The reference is different each month.
        let next = try check(["16/11/2026,VIRGIN MED PYMTS 0067890,-44.00"], [broadband])
        #expect(next.newPrices.map(\.amount) == [44])
        #expect(next.newNames.isEmpty)
        #expect(next.missing.isEmpty)
    }

    @Test func offersToRememberANameFoundByAmountAndDay() throws {
        let broadband = try payment("Virgin Media", 40, due: "2026-08-14")
        let one = try check(["16/11/2026,VIRGIN MED PYMTS,-40.00"], [broadband])
        #expect(one.found.count == 1)
        #expect(one.newNames.map(\.name) == ["VIRGIN MED PYMTS"])
        #expect(one.newNames.map(\.isLikely) == [true])

        // Two companies took the same amount, so it is only a guess.
        let two = try check(["16/11/2026,VIRGIN MED PYMTS,-40.00", "15/11/2026,CORNER SHOP,-40.00"], [broadband])
        #expect(two.newNames.map(\.isLikely) == [false])
    }

    @Test func aRememberedNameIsSaved() throws {
        let container = try ModelContainer(
            for: Schema(SpendzStore.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.insert(try payment("Virgin Media", 40, due: "2026-08-14", bankName: "VIRGIN MED PYMTS"))
        try container.mainContext.save()
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<Payment>()).first)
        #expect(saved.bankName == "VIRGIN MED PYMTS")
    }

    @Test func theImportKnowsARememberedName() throws {
        let transactions = try ["2026-09-14", "2026-10-14", "2026-11-14"].map {
            Statement.Transaction(date: try calendar.day($0), description: "VIRGIN MED PYMTS 001", amountOut: 44, type: nil)
        }
        let broadband = try payment("Virgin Media", 40, due: "2026-08-14", bankName: "VIRGIN MED PYMTS")
        let items = RecurringPayments(transactions: transactions, existing: [broadband], calendar: calendar).items
        #expect(items.map(\.isAlreadyAdded) == [true])
    }

    // MARK: - Helpers

    /// Compares the rows with the payments. Two coffees make the statement cover all of November.
    private func check(
        _ rows: [String], _ payments: [Payment], names: [UUID: String] = [:], today: String = "2026-12-03"
    ) throws -> StatementCheck {
        try check(rows, payments, from: account, names: names, today: today)
    }

    private func check(
        _ rows: [String], _ payments: [Payment], from account: Account?, names: [UUID: String] = [:],
        today: String = "2026-12-03"
    ) throws -> StatementCheck {
        let lines = ["Date,Description,Amount", "01/11/2026,CAFE,-4.10"] + rows + ["30/11/2026,CAFE,-4.30"]
        let statement = try StatementFinder.statement(
            in: [.text(lines.joined(separator: "\n"))], country: .unitedKingdom, calendar: calendar
        )
        return StatementCheck(
            statement: statement, payments: payments, account: account, chosenNames: names, on: try calendar.day(today)
        )
    }

    /// Dates get a time of day, as the form saves one.
    private func payment(
        _ name: String, _ amount: Decimal, share: Decimal? = nil, due: String, _ frequency: PaymentFrequency = .monthly,
        cancelled: String? = nil, ends: String? = nil, bankName: String? = nil
    ) throws -> Payment {
        let payment = Payment(
            name: name, amount: amount, ownShare: share, frequency: frequency,
            paymentDate: try calendar.day(due).addingTimeInterval(15 * 3600), type: .directDebit, category: .other,
            endDate: try ends.map { try calendar.day($0).addingTimeInterval(9 * 3600) }
        )
        payment.cancelledAt = try cancelled.map { try calendar.day($0).addingTimeInterval(18 * 3600) }
        payment.bankName = bankName
        payment.paidFrom = account
        return payment
    }
}
