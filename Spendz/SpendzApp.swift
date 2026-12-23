//
//  SpendzApp.swift
//  Spendz
//
//  Created by Mateen Dayshin Andan on 21/12/2026.
//

import SwiftUI
import SwiftData

@main
struct SpendzApp: App {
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
