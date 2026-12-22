import Foundation
import SwiftData
import Testing
@testable import Spendz

@MainActor
struct PaymentTests {
    @Test func keepsEveryFieldWhenSaved() throws {
        let container = try ModelContainer(
            for: Payment.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let amount = try #require(Decimal(string: "12.99"))
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        container.mainContext.insert(Payment(
            name: "Gym",
            amount: amount,
            frequency: .quarterly,
            paymentDate: date,
            type: .directDebit,
            category: .health,
            account: "Joint card",
            notes: "Off-peak",
            isCancelSoon: true,
            trialEndDate: date,
            cancelURL: URL(string: "https://example.com/cancel")
        ))
        try container.mainContext.save()

        // A second context reads from the store, not from the object just inserted.
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<Payment>()).first)
        #expect(saved.name == "Gym")
        #expect(saved.amount == amount)
        #expect(saved.frequency == .quarterly)
        #expect(saved.paymentDate == date)
        #expect(saved.type == .directDebit)
        #expect(saved.category == .health)
        #expect(saved.account == "Joint card")
        #expect(saved.notes == "Off-peak")
        #expect(saved.isCancelSoon)
        #expect(saved.trialEndDate == date)
        #expect(saved.cancelURL?.absoluteString == "https://example.com/cancel")
    }
}
