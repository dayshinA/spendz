import SwiftData
import SwiftUI

/// Asks for an account's name, then adds the account or renames an existing one.
private struct AccountNameAlert: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Query private var accounts: [Account]
    @Binding var isPresented: Bool
    let renamed: Account?
    let onSave: (Account) -> Void
    @State private var text = ""
    @State private var saveFailed = false

    private var name: String? {
        AccountName.clean(text, existing: accounts.filter { $0.id != renamed?.id }.map(\.name))
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: isPresented) {
                if isPresented { text = renamed?.name ?? "" }
            }
            .alert(renamed == nil ? "New account" : "Rename account", isPresented: $isPresented) {
                TextField("Account name", text: $text)
                    .textInputAutocapitalization(.words)
                Button("Cancel", role: .cancel) {}
                Button("Save account", action: save)
                    .disabled(name == nil)
            } message: {
                Text("Use the bank's name, or something like Joint card.")
            }
            .alert("Couldn't save the account", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
    }

    private func save() {
        guard let name else { return }
        let account = renamed ?? Account(name: name)
        if renamed == nil {
            modelContext.insert(account)
        } else {
            account.name = name
            account.updatedAt = .now
        }
        do {
            try modelContext.save()
            onSave(account)
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}

extension View {
    func accountNameAlert(
        isPresented: Binding<Bool>, renaming account: Account? = nil, onSave: @escaping (Account) -> Void = { _ in }
    ) -> some View {
        modifier(AccountNameAlert(isPresented: isPresented, renamed: account, onSave: onSave))
    }
}
