import Foundation

/// Splits a CSV file into rows of trimmed cells. Rows can differ in length, as bank files often
/// have account details above the table, which Apple's TabularData refuses to read.
nonisolated enum CSVReader {
    static let separators: [Character] = [",", ";", "\t", "|"]

    /// Reads the file's text. Returns nil when it isn't text, such as an Excel or PDF file.
    static func text(from data: Data) -> String? {
        let isUTF16 = data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF])
        let text = isUTF16
            ? String(data: data, encoding: .utf16)
            // Older bank systems export in the Windows encoding.
            : String(data: data, encoding: .utf8) ?? String(data: data, encoding: .windowsCP1252)
        guard let text, !text.hasPrefix("%PDF"), !text.contains("\0") else { return nil }
        // An invisible mark some programs put at the start.
        return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
    }

    /// Leaves out empty rows. Cells in quotes can contain separators, line breaks and doubled quotes.
    static func rows(from text: String, separator: Character) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var cell = ""
        var isQuoted = false
        var closedQuote = false

        func endCell() {
            row.append(cell.trimmingCharacters(in: .whitespacesAndNewlines))
            cell = ""
            closedQuote = false
        }
        func endRow() {
            endCell()
            if row.contains(where: { !$0.isEmpty }) { rows.append(row) }
            row = []
        }

        for character in text {
            if isQuoted {
                if character == "\"" {
                    isQuoted = false
                    closedQuote = true
                } else {
                    cell.append(character)
                }
            } else if character == "\"" && closedQuote {
                // A doubled quote inside quotes stands for one.
                cell.append(character)
                isQuoted = true
            } else if character == "\"" && cell.allSatisfy(\.isWhitespace) {
                cell = ""
                isQuoted = true
            } else if character == separator {
                endCell()
            } else if character.isNewline {
                endRow()
            } else {
                cell.append(character)
            }
        }
        endRow()
        return rows
    }
}
