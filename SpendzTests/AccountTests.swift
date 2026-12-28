import Foundation
import SwiftData
import Testing
@testable import Spendz

@MainActor
struct AccountTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer.inMemory()
    }

    @Test func deletingAnAccountKeepsItsPayments() throws {
        let account = Account(name: "Barclays")
        let payment = payment("Gym")
        context.insert(account)
        context.insert(payment)
        payment.paidFrom = account
        try context.save()
        #expect(account.payments.count == 1)

        try context.deleteAndSave([account])
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<Payment>()).first)
        #expect(saved.name == "Gym")
        #expect(saved.paidFrom == nil)
    }

    @Test func deletingAnAccountKeepsTheIncomeAndSpendingThatUsedIt() throws {
        let account = Account(name: "Barclays")
        account.setBalance(100, isAfterPayments: false)
        let income = Income(name: "Job", amount: 2000)
        let profile = Profile(name: "Sam", country: .unitedKingdom, currency: .pound)
        for model in [account, income, profile] as [any PersistentModel] { context.insert(model) }
        income.paidInto = account
        profile.everydaySpendingFrom = account
        try context.save()

        try context.deleteAndSave([account])
        let fresh = ModelContext(container)
        let savedIncome = try #require(try fresh.fetch(FetchDescriptor<Income>()).first)
        let savedProfile = try #require(try fresh.fetch(FetchDescriptor<Profile>()).first)
        #expect(savedIncome.paidInto == nil)
        #expect(savedProfile.everydaySpendingFrom == nil)
    }

    @Test func turningAnAccountIntoACardRemovesItsBalance() {
        let account = Account(name: "Amex")
        account.setBalance(100, isAfterPayments: true)
        account.kind = .card
        #expect(account.balance == nil)
        #expect(account.balanceUpdatedOn == nil)
    }

    @Test func deletingEverythingRemovesTheCopyFromBeforeTheAppGroup() throws {
        let name = "\(UUID().uuidString).store"
        let store = URL.temporaryDirectory.appending(path: name)
        let oldCopy = URL.applicationSupportDirectory.appending(path: name)
        try Data("old".utf8).write(to: oldCopy)
        let schema = Schema(SpendzStore.models)
        let container = try ModelContainer(
            for: schema, configurations: ModelConfiguration(schema: schema, url: store)
        )

        try SpendzStore.deleteEverything(in: container.mainContext)
        #expect(!FileManager.default.fileExists(atPath: oldCopy.path))
        #expect(FileManager.default.fileExists(atPath: store.path))
    }

    @Test func deletingEverythingLeavesNothingBehind() throws {
        let account = Account(name: "GCB Bank")
        let payment = payment("Gym")
        context.insert(account)
        context.insert(payment)
        payment.paidFrom = account
        payment.changePrice(to: 12, frequency: .monthly)
        context.insert(Income(amount: 2000))
        let goal = SavingsGoal(name: "Holiday", target: 500, plan: .monthly(50))
        context.insert(goal)
        goal.log(20)
        // The currency doesn't have to match the country.
        context.insert(Profile(name: "Sam", country: .ghana, currency: .pound))
        try context.save()
        let profile = try #require(try ModelContext(container).fetch(FetchDescriptor<Profile>()).first)
        #expect(profile.country == .ghana)
        #expect(profile.currency == .pound)

        try SpendzStore.deleteEverything(in: context)
        let fresh = ModelContext(container)
        #expect(try fresh.fetchCount(FetchDescriptor<Payment>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<PriceChange>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<Income>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<Account>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<Profile>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<SavingsGoal>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<SavingsEntry>()) == 0)
    }

    @Test func typedNamesBecomeSharedAccounts() throws {
        context.insert(Account(name: "Barclays"))
        for (name, typed) in [("Gym", "barclays"), ("Rent", "Joint card"), ("Phone", "joint card"), ("Films", "")] {
            let payment = payment(name)
            payment.typedAccount = typed
            context.insert(payment)
        }
        try SpendzStore.adoptTypedAccounts(in: context)

        let payments = try context.fetch(FetchDescriptor<Payment>())
        let accountOf = Dictionary(uniqueKeysWithValues: payments.map { ($0.name, $0.paidFrom) })
        #expect(accountOf["Gym"]??.name == "Barclays")
        #expect(accountOf["Rent"]??.id != nil)
        #expect(accountOf["Rent"]??.id == accountOf["Phone"]??.id)
        #expect(accountOf["Films"]??.id == nil)
        #expect(payments.allSatisfy { $0.typedAccount.isEmpty })
        #expect(try context.fetchCount(FetchDescriptor<Account>()) == 2)
    }

    private func payment(_ name: String) -> Payment {
        Payment(name: name, amount: 10, frequency: .monthly, paymentDate: .now, type: .bill, category: .other)
    }
}
