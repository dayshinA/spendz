import Foundation
import PDFKit

/// A statement file's contents, before its layout is known.
nonisolated enum StatementFile: Sendable {
    case text(String)
    /// The words on each page of a PDF.
    case pages([[StatementWord]])
}

/// A word on a PDF page, measured in points from the page's lower-left corner.
nonisolated struct StatementWord: Sendable {
    let text: String
    let frame: CGRect
}

nonisolated enum StatementProblem: Error {
    case unreadable, locked, noText, notAStatement, differentLayouts
}

/// Opens CSV and PDF files.
nonisolated enum StatementReader {
    /// The password is tried on every locked PDF, as a bank uses the same one each month.
    static func files(from contents: [Data], password: String? = nil) throws(StatementProblem) -> [StatementFile] {
        var files: [StatementFile] = []
        for data in contents {
            if data.starts(with: Data("%PDF".utf8)) {
                files.append(.pages(try pages(in: data, password: password)))
            } else if let text = CSVReader.text(from: data) {
                files.append(.text(text))
            } else {
                throw .unreadable
            }
        }
        return files
    }

    private static func pages(in data: Data, password: String?) throws(StatementProblem) -> [[StatementWord]] {
        guard let document = PDFDocument(data: data) else { throw .unreadable }
        if document.isLocked {
            guard let password, document.unlock(withPassword: password) else { throw .locked }
        }
        let pages = (0..<document.pageCount).compactMap(document.page).map(words)
        // A scan is a picture of a statement, with no text to read.
        guard pages.contains(where: { !$0.isEmpty }) else { throw .noText }
        return pages
    }

    private static func words(on page: PDFPage) -> [StatementWord] {
        guard let text = page.string else { return [] }
        return text.split(whereSeparator: \.isWhitespace).compactMap { word in
            // `characterBounds(at:)` doesn't count line breaks, so its positions drift from the text's.
            page.selection(for: NSRange(word.startIndex..<word.endIndex, in: text)).map {
                StatementWord(text: String(word), frame: $0.bounds(for: page))
            }
        }
    }
}
