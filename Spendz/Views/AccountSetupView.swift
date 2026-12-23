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
                Text("Add the accounts and cards your payments come from. You can change them later.")
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Color.clear)
            AccountsSection(country: country)
        }
        .screenBackground()
        .navigationTitle("Your accounts")
        .safeAreaInset(edge: .bottom) {
            SetupButton(title: "Finish", action: finish)
        }
        .alert("Couldn't save your details", isPresented: $saveFailed) {
        } message: {
            Text("Please try again.")
        }
    }

    private func finish() {
        modelContext.insert(Profile(name: name, country: country, currency: currency))
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
