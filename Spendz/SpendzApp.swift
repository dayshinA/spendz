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
    var body: some Scene {
        WindowGroup {
            PaymentListView()
        }
        .modelContainer(for: [Payment.self, Income.self])
    }
}
