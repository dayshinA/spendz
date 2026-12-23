import Foundation
import SwiftData
import Testing
@testable import Spendz

@MainActor
struct SeveralIncomesTests {
    private let calendar = Calendar.london

    @Test func addsUpRegularIncomeAndKeepsOneOffMoneyApart() throws {
        let totals = IncomeTotals(incomes: try incomes(), on: try calendar.day("2026-01-14"), calendar: calendar)
        // 2,000 a month, and 30 a week as 130 a month.
        #expect(totals.monthly == 2130)
        #expect(totals.extraThisMonth == 50)

        let costs = PaymentTotals(amount: 500, frequency: .monthly)
        #expect(WhatsLeft(monthlyIncome: try #require(totals.monthly), totals: costs).monthly == 1630)
        let ableToSave = AbleToSave(
            monthlyIncome: totals.monthly, everydaySpending: 130, payments: [], goals: [], from: .now
        )
        #expect(ableToSave?.monthly == 2000)
    }

    @Test(arguments: [("2026-01-01", 50), ("2026-01-31", 50), ("2025-12-31", 0), ("2026-02-01", 0)])
    func extraMoneyOnlyCountsInItsOwnMonth(today: String, expected: Decimal) throws {
        let gift = Income(name: "Aunt", amount: 50, tag: .gift, receivedOn: try calendar.day("2026-01-12"))
        let totals = IncomeTotals(incomes: [gift], on: try calendar.day(today), calendar: calendar)
        #expect(totals.monthly == nil)
        #expect(totals.extraThisMonth == expected)
    }

    @Test func leftUntilPaydayFollowsOnlyTheMainPay() throws {
        let today = try calendar.day("2026-01-14")
        let mainPay = try #require(try incomes().mainPay)
        // The weekly income arrives sooner, on 16 January.
        let left = try #require(LeftUntilPayday(
            income: mainPay, payments: [], from: today, calendar: calendar
        ))
        #expect(calendar.text(left.nextPayday) == "2026-01-28")
        #expect(left.amount == 2000)
    }

    @Test func mainPayIsTheOnlyRegularIncomeOrTheChosenOne() {
        let gift = Income(name: "Gift", amount: 50, receivedOn: .now)
        let job = Income(name: "Job", amount: 2000)
        let family = Income(name: "Family", amount: 100)
        #expect([gift].mainPay == nil)
        #expect([gift, job].mainPay?.name == "Job")
        #expect([job, family].mainPay == nil)
        family.isMainPay = true
        #expect([job, family].mainPay?.name == "Family")
    }

    @Test func breakdownByTagAddsUpToItsTotal() throws {
        let breakdown = IncomeBreakdown(
            incomes: try incomes(), payments: PaymentTotals(amount: 500, frequency: .monthly),
            on: try calendar.day("2026-01-14"), calendar: calendar
        )
        #expect(breakdown.items.map(\.tag) == [.work, .family, .gift])
        #expect(breakdown.items.map(\.amount) == [2000, 130, 50])
        #expect(breakdown.total == 2180)
    }

    @Test(arguments: [(Decimal(500), Decimal(1500)), (2000, 0), (2100, -100)])
    func comparesOnlyWorkPayWithThePayments(cost: Decimal, left: Decimal) throws {
        let payments = PaymentTotals(amount: cost, frequency: .monthly)
        #expect(IncomeBreakdown(incomes: try incomes(), payments: payments, on: .now).workPayLeft == left)
        let family = Income(name: "Mum", amount: 100, tag: .family)
        #expect(IncomeBreakdown(incomes: [family], payments: payments, on: .now).workPayLeft == nil)
    }

    @Test func theSavedIncomeCarriesOverOnce() throws {
        let container = try ModelContainer(
            for: Schema(SpendzStore.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let old = Income(amount: 2150, paydayOfMonth: 30)
        old.oldEverydaySpending = 400
        context.insert(old)
        let profile = Profile(name: "Sam", country: .unitedKingdom, currency: .pound)
        context.insert(profile)

        try SpendzStore.adoptSingleIncome(in: context)
        #expect(old.name == "Work")
        #expect(old.tag == .work)
        #expect(old.isMainPay)
        #expect(old.amount == 2150)
        #expect(old.paydayOfMonth == 30)
        #expect(profile.everydaySpending == 400)

        // Later changes stay as they are the next time the app opens.
        old.name = "Shop"
        profile.everydaySpending = nil
        try SpendzStore.adoptSingleIncome(in: context)
        #expect(old.name == "Shop")
        #expect(profile.everydaySpending == nil)
    }

    /// Work pay on the 28th, a weekly amount from family, and a gift on 12 January 2026.
    private func incomes() throws -> [Income] {
        [
            Income(name: "Mum", amount: 30, tag: .family, schedule: .weekly, knownPayday: try calendar.day("2026-01-16")),
            Income(name: "Job", amount: 2000, tag: .work, paydayOfMonth: 28, isMainPay: true),
            Income(name: "Aunt", amount: 50, tag: .gift, receivedOn: try calendar.day("2026-01-12")),
        ]
    }
}
