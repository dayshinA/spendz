import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Finds repeating payments in a bank statement the user picks. Nothing is saved until they tap Add,
/// and the file is read once and never kept.
struct ImportStatementView: View {
    /// Closes the import once the payments are added.
    let onFinish: () -> Void

    @Query private var payments: [Payment]
    @Query private var profiles: [Profile]
    @State private var isChoosingFile = false
    @State private var isReading = false
    @State private var statement: Statement?
    @State private var problem: Problem?

    private enum Problem {
        case unreadable, notAStatement

        var message: LocalizedStringResource {
            switch self {
            case .unreadable: "Spendz couldn't open that file. Make sure it's a CSV file, not a PDF or a spreadsheet."
            case .notAStatement: "Spendz couldn't find a list of payments with dates and amounts in that file. Choose a statement saved as CSV."
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                IconTile(systemImage: "doc.text.magnifyingglass", color: .balanceTop, size: 72)
                VStack(spacing: 8) {
                    Text("Find your payments in a statement")
                        .font(.title2.bold())
                    Text("Download a statement as a CSV file from your bank's website or app, then choose it here. Three months or more works best.")
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                Button(action: chooseFile) {
                    Text("Choose a file")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.balanceTop)
                .disabled(isReading)
                if isReading {
                    ProgressView("Reading the statement")
                }
                if let problem {
                    Label {
                        Text(problem.message)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .foregroundStyle(.red)
                }
                Label("The file is read on this phone. Spendz doesn't keep it or send it anywhere.", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .background(.canvas)
        .navigationTitle("Import a statement")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $isChoosingFile,
            // Some banks save CSV files with a .txt or .tsv ending.
            allowedContentTypes: [.commaSeparatedText, .tabSeparatedText, .delimitedText, .plainText]
        ) { result in
            guard case .success(let url) = result else {
                problem = .unreadable
                return
            }
            Task { await read(url) }
        }
        .navigationDestination(item: $statement) { statement in
            if statement.doubts.isEmpty {
                FoundPaymentsView(statement: statement, existing: payments, onFinish: onFinish)
            } else {
                StatementQuestionsView(statement: statement, existing: payments, onFinish: onFinish)
            }
        }
    }

    private func chooseFile() {
        problem = nil
        #if DEBUG
        // The system's file picker can't be relied on in UI tests, so they pass the file itself instead.
        if let file = UserDefaults.standard.string(forKey: "testStatement"),
           let text = Data(base64Encoded: file).flatMap(CSVReader.text) {
            find(in: text)
            return
        }
        #endif
        isChoosingFile = true
    }

    private func read(_ url: URL) async {
        isReading = true
        defer { isReading = false }
        guard let text = await Self.text(of: url) else {
            problem = .unreadable
            return
        }
        find(in: text)
    }

    private func find(in text: String) {
        statement = StatementFinder.statement(in: text, country: profiles.first?.country ?? .unitedKingdom)
        if statement == nil { problem = .notAStatement }
    }

    /// Reads away from the main thread, as a file in iCloud may have to download first.
    @concurrent private nonisolated static func text(of url: URL) async -> String? {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return CSVReader.text(from: data)
    }
}

#Preview {
    NavigationStack {
        ImportStatementView {}
    }
    .modelContainer(for: SpendzStore.models, inMemory: true)
}
