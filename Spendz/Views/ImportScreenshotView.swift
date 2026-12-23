import PhotosUI
import SwiftData
import SwiftUI

/// Finds payments in screenshots the user picks. Nothing is saved until they tap Add, and the pictures aren't kept.
struct ImportScreenshotView: View {
    /// Closes the import once the payments are added.
    let onFinish: () -> Void

    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var isChoosing = false
    @State private var isReading = false
    @State private var chosen: [PhotosPickerItem] = []
    @State private var found: ScreenshotPayments?
    @State private var problem: LocalizedStringResource?

    var body: some View {
        ImportPage(
            systemImage: "text.viewfinder",
            heading: "Find your payments in a screenshot",
            explanation: "Take a screenshot of the direct debits or standing orders in your bank's app, or of your subscriptions in the App Store, then choose it here.",
            button: "Choose screenshots",
            reading: isReading ? "Reading your screenshots" : nil,
            problem: problem,
            action: choose
        ) {
            Label("The screen has to show each payment's name and amount. You can fill in a missing date or frequency afterwards.", systemImage: "checklist")
            Label("If the list is long, scroll and take several screenshots. Payments that appear twice are only listed once.", systemImage: "rectangle.stack")
            Label("The pictures are read on this phone. Spendz doesn't keep them or send them anywhere.", systemImage: "lock.fill")
        }
        .navigationTitle("Import from a screenshot")
        .navigationBarTitleDisplayMode(.inline)
        // The picker only shares the pictures the user chooses, so it needs no permission.
        .photosPicker(isPresented: $isChoosing, selection: $chosen, maxSelectionCount: 10, selectionBehavior: .ordered, matching: .images)
        .onChange(of: chosen) {
            guard !chosen.isEmpty else { return }
            let items = chosen
            chosen = []
            Task { await open(items) }
        }
        .navigationDestination(isPresented: Binding { found != nil } set: { if !$0 { found = nil } }) {
            if let found {
                FoundPaymentsView(screenshot: found, onFinish: onFinish)
            }
        }
    }

    private func choose() {
        problem = nil
        #if DEBUG
        // The system's photo picker can't be relied on in UI tests, so they pass the picture itself instead.
        if let image = UserDefaults.standard.string(forKey: "testScreenshot").flatMap({ Data(base64Encoded: $0) }) {
            Task { await read([image]) }
            return
        }
        #endif
        isChoosing = true
    }

    private func open(_ items: [PhotosPickerItem]) async {
        isReading = true
        defer { isReading = false }
        var images: [Data] = []
        for item in items {
            guard let image = try? await item.loadTransferable(type: Data.self) else {
                problem = "Spendz couldn't open that picture. Please try another."
                return
            }
            images.append(image)
        }
        await read(images)
    }

    private func read(_ images: [Data]) async {
        isReading = true
        defer { isReading = false }
        var screens: [[ScreenshotText]] = []
        for image in images {
            guard let texts = try? await ScreenshotReader.texts(in: image) else {
                problem = "Spendz couldn't read that picture. Please try another."
                return
            }
            screens.append(texts)
        }
        let result = ScreenshotPayments(
            screens: screens, existing: payments, country: profiles.first?.country ?? .unitedKingdom
        )
        if result.items.isEmpty {
            problem = "Spendz couldn't find any payments with a name and an amount. Choose a screenshot of a list that shows both."
        } else {
            found = result
        }
    }
}

#Preview {
    NavigationStack {
        ImportScreenshotView {}
    }
    .modelContainer(for: SpendzStore.models, inMemory: true)
}
