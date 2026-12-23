import Foundation
import SwiftData
import Testing
@testable import Spendz

/// Today is midday on 14 January 2026, with a gift of 200 and a goal of 500.
@MainActor
struct SavingsOfferTests {
    private let calendar = Calendar.london
    private let container: ModelContainer
    private let goal = SavingsGoal(name: "Holiday", target: 500, plan: .monthly(100))
    private let gift: Income
    private let now: Date

    init() throws {
        container = try ModelContainer(
            for: Schema(SpendzStore.models),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        now = try calendar.day("2026-01-14").addingTimeInterval(12 * 3600)
        gift = Income(name: "Aunt", amount: 200, tag: .gift, receivedOn: try calendar.day("2026-01-14"))
        container.mainContext.insert(goal)
        container.mainContext.insert(gift)
    }

    @Test func acceptingUpdatesTheGoalsProgressAndStopsAsking() throws {
        try #require(offer()).accept(125, towards: goal, on: now)
        let progress = SavingsProgress(goal: goal, from: now, calendar: calendar)
        #expect(goal.saved == 125)
        #expect(progress.share == 0.25)
        #expect(progress.remaining == 375)
        #expect(gift.amount == 200)
        #expect(offer() == nil)
    }

    @Test func decliningChangesNothingAndStopsAsking() throws {
        try #require(offer()).decline()
        #expect(goal.entries.isEmpty)
        #expect(gift.amount == 200)
        #expect(offer() == nil)
    }

    @Test(arguments: [("2025-12-13", false), ("2025-12-14", true), ("2026-01-14", true), ("2026-01-15", false)])
    func asksOnlyOnceTheMoneyHasArrivedRecently(day: String, isOffered: Bool) throws {
        gift.receivedOn = try calendar.day(day)
        #expect((offer() != nil) == isOffered)
    }

    @Test func needsAnUnreachedGoalAndOneOffMoney() {
        gift.receivedOn = nil
        #expect(offer() == nil)
        gift.receivedOn = now
        goal.log(500, on: now)
        #expect(offer() == nil)
    }

    private func offer() -> SavingsOffer? {
        SavingsOffer(incomes: [gift], goals: [goal], on: now, calendar: calendar)
    }
}
