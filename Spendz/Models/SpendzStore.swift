import Foundation
import SwiftData

/// Where the app keeps its data: in its app group, so that the widgets can read it.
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

    /// For the widgets, which only read. Nil until the app has made the store: if a widget made it first,
    /// SwiftData would no longer copy over what the app saved before it had an app group.
    static func makeReadOnlyContainer() throws -> ModelContainer? {
        let schema = Schema(models)
        let configuration = ModelConfiguration(schema: schema, allowsSave: false)
        guard FileManager.default.fileExists(atPath: configuration.url.path) else { return nil }
        return try ModelContainer(for: schema, configurations: configuration)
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
        for configuration in context.container.configurations {
            try removeCopy(of: configuration.url)
        }
    }

    /// Removes the copy from before the app had an app group. SwiftData leaves it in place when it moves the data.
    private static func removeCopy(of store: URL) throws {
        let old = URL.applicationSupportDirectory.appending(path: store.lastPathComponent)
        guard old != store else { return }
        // SQLite keeps two more files beside a store.
        for path in ["", "-shm", "-wal"].map({ old.path + $0 }) where FileManager.default.fileExists(atPath: path) {
            try FileManager.default.removeItem(atPath: path)
        }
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
            let match = accounts.first { $0.name.isSameName(as: name) }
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
