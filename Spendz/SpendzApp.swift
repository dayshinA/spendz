import SwiftUI
import SwiftData

@main
struct SpendzApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    private let container: ModelContainer

    init() {
        do {
            container = try SpendzStore.makeContainer()
            try SpendzStore.adoptTypedAccounts(in: container.mainContext)
            try SpendzStore.adoptSingleIncome(in: container.mainContext)
        } catch {
            fatalError("Couldn't open the data store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
