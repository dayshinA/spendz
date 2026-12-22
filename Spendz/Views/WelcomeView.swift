import SwiftData
import SwiftUI

/// The first screen of the setup, which asks for the user's name.
struct WelcomeView: View {
    @State private var name = ""
    @State private var isChoosingAccounts = false
    @FocusState private var isNameFocused: Bool

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    IconTile(systemImage: "creditcard.fill", color: .accentColor)
                    Text("Welcome to Spendz")
                        .font(.largeTitle.bold())
                    Text("See what your subscriptions and bills cost, and what's left of your income.")
                        .foregroundStyle(.secondary)
                    Text("What's your name?")
                        .font(.headline)
                        .padding(.top, 16)
                    TextField("Your name", text: $name)
                        .textContentType(.givenName)
                        .submitLabel(.continue)
                        .focused($isNameFocused)
                        .onSubmit(goOn)
                        .card()
                    Text("Everything you enter stays on this phone.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                SetupButton(title: "Continue", action: goOn)
                    .disabled(trimmedName.isEmpty)
            }
            .navigationDestination(isPresented: $isChoosingAccounts) {
                AccountSetupView(name: trimmedName)
            }
        }
    }

    private func goOn() {
        guard !trimmedName.isEmpty else { return }
        isNameFocused = false
        isChoosingAccounts = true
    }
}

#Preview {
    WelcomeView()
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
