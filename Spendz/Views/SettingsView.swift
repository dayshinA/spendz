import SwiftData
import SwiftUI

/// Changes what was given in the first-start setup and how the app looks, or deletes everything.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    /// Looked up rather than passed in, so the screen closes safely when the profile is deleted.
    @Query private var profiles: [Profile]
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.system
    @State private var name: String
    @State private var isConfirmingDelete = false
    @State private var saveFailed = false
    @State private var deleteFailed = false

    init(name: String) {
        _name = State(initialValue: name)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let profile = profiles.first {
                    Section("Your name") {
                        TextField("Your name", text: $name)
                            .textContentType(.givenName)
                    }
                    RegionPickers(
                        country: Binding { profile.country } set: {
                            profile.country = $0
                            profile.updatedAt = .now
                        },
                        currency: Binding { profile.currency } set: {
                            profile.currency = $0
                            profile.updatedAt = .now
                        }
                    )
                    Section("Appearance") {
                        Picker("Appearance", selection: $appearance) {
                            ForEach(Appearance.allCases) { Text($0.title) }
                        }
                        .pickerStyle(.segmented)
                    }
                    AccountsSection(country: profile.country)
                    Section {
                        Button("Take the tour again") {
                            profile.needsTour = true
                            profile.seenGuides = []
                            save()
                        }
                        .disabled(trimmedName.isEmpty)
                    } footer: {
                        Text("Also explains each screen again the next time you open it.")
                    }
                    deleteSection
                }
            }
            .screenBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .screenGuide(.settings)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            // A swipe down would lose a new name.
            .interactiveDismissDisabled(name != profiles.first?.name)
            .alert("Couldn't save your settings", isPresented: $saveFailed) {
            } message: {
                Text("Please try again.")
            }
            .alert("Couldn't delete your account", isPresented: $deleteFailed) {
            } message: {
                Text("Nothing was deleted. Please try again.")
            }
        }
    }

    private var deleteSection: some View {
        Section {
            Button("Delete my Spendz account", role: .destructive) { isConfirmingDelete = true }
                .alert("Delete your Spendz account?", isPresented: $isConfirmingDelete) {
                    Button("Cancel", role: .cancel) {}
                    Button("Delete everything", role: .destructive, action: deleteEverything)
                } message: {
                    Text("Your name, accounts, payments, price history and income will be permanently deleted from this phone. You can't get them back.")
                }
        } footer: {
            Text("Deletes everything you've entered and starts again from the setup. It doesn't cancel any payments.")
        }
    }

    private func save() {
        if let profile = profiles.first, trimmedName != profile.name {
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

    private func deleteEverything() {
        do {
            try SpendzStore.deleteEverything(in: modelContext)
        } catch {
            deleteFailed = true
            return
        }
        appearance = .system
        // The tabs that normally keep reminders in step are gone by now.
        ReminderScheduler.removeAll()
        dismiss()
    }
}
