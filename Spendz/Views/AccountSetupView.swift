import SwiftData
import SwiftUI

/// The last screen of the setup. Finishing it saves the name, which opens the app.
struct AccountSetupView: View {
    let name: String
    let country: Country
    let currency: Currency

    @Environment(\.modelContext) private var modelContext
    @State private var saveFailed = false

    var body: some View {
        Form {
            Section {
                Text("Add the accounts and cards you use. You can also add what's in each one today, or leave that for later.")
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Color.clear)
            AccountsSection(country: country)
                // There is no profile to take it from yet.
                .environment(\.currency, currency)
        }
        .screenBackground()
        .navigationTitle("Your accounts")
        .safeAreaInset(edge: .bottom) {
            SetupButton(title: "Finish", action: finish)
        }
        .failureAlert("Couldn't save your details", isPresented: $saveFailed)
    }

    private func finish() {
        modelContext.insert(Profile(name: name, country: country, currency: currency))
        do {
            try modelContext.saveOrRollback()
        } catch {
            saveFailed = true
        }
    }
}
