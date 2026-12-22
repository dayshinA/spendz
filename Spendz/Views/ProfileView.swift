import SwiftData
import SwiftUI

/// Changes the name and accounts given in the first-start setup.
struct ProfileView: View {
    let profile: Profile

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name: String
    @State private var saveFailed = false

    init(profile: Profile) {
        self.profile = profile
        _name = State(initialValue: profile.name)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Your name") {
                    TextField("Your name", text: $name)
                        .textContentType(.givenName)
                }
                AccountsSection()
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            // A swipe down would lose a new name.
            .interactiveDismissDisabled(name != profile.name)
            .alert("Couldn't save your name", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func save() {
        if trimmedName != profile.name {
            profile.name = trimmedName
            profile.updatedAt = .now
        }
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveFailed = true
        }
    }
}
