import SwiftData
import SwiftUI

/// The user's accounts, with ways to add, rename and delete them. Changes are saved at once.
struct AccountsSection: View {
    let country: Country

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Account.name) private var accounts: [Account]
    @State private var isNaming = false
    @State private var renamedAccount: Account?
    @State private var changeFailed = false

    var body: some View {
        let suggestions = AccountName.suggestions(for: country, existing: accounts.map(\.name))

        Section {
            ForEach(accounts) { account in
                Button {
                    renamedAccount = account
                    isNaming = true
                } label: {
                    Label(account.name, systemImage: "building.columns.fill")
                }
                .foregroundStyle(.primary)
                .accessibilityHint("Renames the account")
            }
            .onDelete { offsets in delete(offsets.map { accounts[$0] }) }
            Button("Add account", systemImage: "plus") {
                renamedAccount = nil
                isNaming = true
            }
            .accountNameAlert(isPresented: $isNaming, renaming: renamedAccount)
        } header: {
            Text("Accounts and cards")
        } footer: {
            if !accounts.isEmpty {
                Text("Tap an account to rename it, or swipe left to delete it. Its payments stay in the app.")
            }
        }
        .alert("Couldn't save the change", isPresented: $changeFailed) {
        } message: {
            Text("Please try again.")
        }

        if !suggestions.isEmpty {
            Section("Quick add") {
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(suggestions, id: \.self) { name in
                            Button(name) { add(name) }
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.capsule)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .listRowInsets(.init())
                .listRowBackground(Color.clear)
            }
        }
    }

    private func add(_ name: String) {
        modelContext.insert(Account(name: name))
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            changeFailed = true
        }
    }

    private func delete(_ accounts: [Account]) {
        do {
            try modelContext.deleteAndSave(accounts)
        } catch {
            changeFailed = true
        }
    }
}
