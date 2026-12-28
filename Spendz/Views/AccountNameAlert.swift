import SwiftData
import SwiftUI

/// Asks for a new account's name, then adds the account.
private struct AccountNameAlert: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Query private var accounts: [Account]
    @Binding var isPresented: Bool
    let onSave: (Account) -> Void
    @State private var text = ""
    @State private var saveFailed = false

    private var name: String? {
        AccountName.clean(text, existing: accounts.map(\.name))
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: isPresented) {
                if isPresented { text = "" }
            }
            .alert("New account", isPresented: $isPresented) {
                TextField("Account name", text: $text)
                    .textInputAutocapitalization(.words)
                Button("Cancel", role: .cancel) {}
                Button("Save account", action: save)
                    .disabled(name == nil)
            } message: {
                Text("Use the bank's name, or something like Joint card.")
            }
            .failureAlert("Couldn't save the account", isPresented: $saveFailed)
    }

    private func save() {
        guard let name else { return }
        let account = Account(name: name)
        modelContext.insert(account)
        do {
            try modelContext.saveOrRollback()
            onSave(account)
        } catch {
            saveFailed = true
        }
    }
}

extension View {
    func accountNameAlert(
        isPresented: Binding<Bool>, onSave: @escaping (Account) -> Void = { _ in }
    ) -> some View {
        modifier(AccountNameAlert(isPresented: isPresented, onSave: onSave))
    }
}
