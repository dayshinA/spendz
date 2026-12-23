import Foundation
import SwiftData

/// Where the app keeps its data.
enum SpendzStore {
    static let models: [any PersistentModel.Type] = [
        Payment.self, Income.self, Account.self, Profile.self, SavingsGoal.self,
    ]

    static func makeContainer() throws -> ModelContainer {
        let schema = Schema(models)
        #if DEBUG
        // UI tests name their own store, so they start empty and never touch the real data.
        if let name = UserDefaults.standard.string(forKey: "testStore") {
            let url = URL.temporaryDirectory.appending(path: "\(name).store")
            return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
        }
        #endif
        return try ModelContainer(for: schema)
    }

    /// Deletes all the user's data, which returns the app to the first-start setup.
    static func deleteEverything(in context: ModelContext) throws {
        // Old prices are deleted with their payments, and logged savings with their goals.
        var saved: [any PersistentModel] = []
        saved += try context.fetch(FetchDescriptor<Payment>())
        saved += try context.fetch(FetchDescriptor<Income>())
        saved += try context.fetch(FetchDescriptor<Account>())
        saved += try context.fetch(FetchDescriptor<Profile>())
        saved += try context.fetch(FetchDescriptor<SavingsGoal>())
        try context.deleteAndSave(saved)
    }

    /// Brings over the one income the app kept before there could be several: it gets a name and becomes the main pay,
    /// and its everyday spending moves to the profile.
    static func adoptSingleIncome(in context: ModelContext) throws {
        let old = try context.fetch(FetchDescriptor<Income>(
            predicate: #Predicate { $0.name == "" }, sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        ))
        guard let income = old.first, let profile = try context.fetch(FetchDescriptor<Profile>()).first else { return }
        income.name = String(localized: income.tag.title)
        income.isMainPay = true
        profile.everydaySpending = income.oldEverydaySpending
        income.oldEverydaySpending = nil
        try context.save()
    }

    /// Turns account names typed before accounts existed into accounts, and links their payments.
    static func adoptTypedAccounts(in context: ModelContext) throws {
        let typed = try context.fetch(FetchDescriptor<Payment>(predicate: #Predicate { $0.typedAccount != "" }))
        guard !typed.isEmpty else { return }
        var accounts = try context.fetch(FetchDescriptor<Account>())
        for payment in typed {
            let name = payment.typedAccount
            let match = accounts.first { AccountName.isSame($0.name, name) }
            let account = match ?? Account(name: name)
            if match == nil {
                context.insert(account)
                accounts.append(account)
            }
            payment.paidFrom = account
            payment.typedAccount = ""
        }
        try context.save()
    }
}
