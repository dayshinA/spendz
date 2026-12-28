import SwiftData
import SwiftUI

/// Chooses the account some money goes into or leaves from. Shows nothing while there are no accounts to choose.
struct AccountPicker: View {
    let title: LocalizedStringKey
    @Binding var selection: Account?
    let kinds: [AccountKind]

    @Query(sort: \Account.name) private var accounts: [Account]

    var body: some View {
        // Keeps one chosen before its type changed.
        let choices = accounts.filter { kinds.contains($0.kind) || $0.id == selection?.id }

        if !choices.isEmpty {
            Section {
                Picker(title, selection: $selection) {
                    Text("Not set").tag(nil as Account?)
                    ForEach(choices) { Text($0.name).tag($0 as Account?) }
                }
            } footer: {
                if selection == nil, let only = accounts.onlyCurrentAccount {
                    Text("Counts as \(only.name), your only current account, unless you choose another.")
                } else {
                    Text("Used to estimate your account balances.")
                }
            }
        }
    }
}
