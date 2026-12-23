import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Finds repeating payments in the bank statements the user picks. Nothing is saved until they tap Add,
/// and the files are read once and never kept.
struct ImportStatementView: View {
    /// Closes the import once the payments are added.
    let onFinish: () -> Void

    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var isChoosingFiles = false
    @State private var isReading = false
    @State private var statement: Statement?
    @State private var problem: StatementProblem?
    /// Files waiting for a password. Nil when none are locked.
    @State private var lockedFiles: [Data]?
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                IconTile(systemImage: "doc.text.magnifyingglass", color: .balanceTop, size: 72)
                VStack(spacing: 8) {
                    Text("Find your payments in a statement")
                        .font(.title2.bold())
                    Text("Download your statements from your bank's website or app as CSV or PDF, then choose them here. CSV is the most accurate.")
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                Button {
                    chooseFiles()
                } label: {
                    Text("Choose files")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.balanceTop)
                .disabled(isReading)
                if isReading {
                    ProgressView("Reading your statements")
                }
                if let problem {
                    Label {
                        Text(problem.message)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .foregroundStyle(.red)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Label("Spendz needs three months or more to see what repeats. If each statement covers one month, choose several from the same account.", systemImage: "calendar")
                    Label("The files are read on this phone. Spendz doesn't keep them or send them anywhere.", systemImage: "lock.fill")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .background(.canvas)
        .navigationTitle("Import a statement")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $isChoosingFiles,
            // Some banks save CSV files with a .txt or .tsv ending.
            allowedContentTypes: [.commaSeparatedText, .tabSeparatedText, .delimitedText, .plainText, .pdf],
            allowsMultipleSelection: true
        ) { result in
            guard case .success(let urls) = result else {
                problem = .unreadable
                return
            }
            Task { await open(urls) }
        }
        .alert(
            "Enter the PDF's password",
            isPresented: Binding { lockedFiles != nil } set: { if !$0 { lockedFiles = nil } },
            presenting: lockedFiles
        ) { files in
            SecureField("Password", text: $password)
            Button("Cancel", role: .cancel) { password = "" }
            Button("Open") {
                let typed = password
                password = ""
                Task { await read(files, password: typed) }
            }
        } message: { _ in
            // The screen's own message is hidden behind this alert.
            Text(problem == .locked ? StatementProblem.locked.message : "Your bank locked this statement. Its email or website usually says what the password is. Spendz doesn't keep it.")
        }
        .navigationDestination(item: $statement) { statement in
            if statement.doubts.isEmpty {
                FoundPaymentsView(statement: statement, existing: payments, onFinish: onFinish)
            } else {
                StatementQuestionsView(statement: statement, existing: payments, onFinish: onFinish)
            }
        }
    }

    private func chooseFiles() {
        problem = nil
        #if DEBUG
        // The system's file picker can't be relied on in UI tests, so they pass the file itself instead.
        if let file = UserDefaults.standard.string(forKey: "testStatement").flatMap({ Data(base64Encoded: $0) }) {
            Task { await read([file]) }
            return
        }
        #endif
        isChoosingFiles = true
    }

    private func open(_ urls: [URL]) async {
        isReading = true
        defer { isReading = false }
        guard let files = await Self.contents(of: urls) else {
            problem = .unreadable
            return
        }
        await read(files)
    }

    private func read(_ contents: [Data], password: String? = nil) async {
        isReading = true
        defer { isReading = false }
        do throws(StatementProblem) {
            let files = try await Self.files(from: contents, password: password)
            statement = try StatementFinder.statement(in: files, country: profiles.first?.country ?? .unitedKingdom)
            problem = nil
        } catch {
            problem = error == .locked && password == nil ? nil : error
            if error == .locked { lockedFiles = contents }
        }
    }

    /// Reads away from the main thread, as a file in iCloud may have to download first.
    @concurrent private nonisolated static func contents(of urls: [URL]) async -> [Data]? {
        var contents: [Data] = []
        for url in urls {
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url) else { return nil }
            contents.append(data)
        }
        return contents
    }

    @concurrent private nonisolated static func files(
        from contents: [Data], password: String?
    ) async throws(StatementProblem) -> [StatementFile] {
        try StatementReader.files(from: contents, password: password)
    }
}

private extension StatementProblem {
    var message: LocalizedStringResource {
        switch self {
        case .unreadable: "Spendz couldn't open that file. Choose a statement saved as CSV or PDF, not a spreadsheet."
        case .locked: "That password didn't open the statement. Please try again."
        case .noText: "That PDF is a scan or a photo, so there's no text to read. Download the statement from your bank instead."
        case .notAStatement: "Spendz couldn't find payments with dates and amounts in every file you chose. If your bank offers CSV, try that instead."
        case .differentLayouts: "Those files don't share one layout. Choose statements from one account at a time, all CSV or all PDF."
        }
    }
}

#Preview {
    NavigationStack {
        ImportStatementView {}
    }
    .modelContainer(for: SpendzStore.models, inMemory: true)
}
