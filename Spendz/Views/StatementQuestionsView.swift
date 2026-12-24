import SwiftUI

/// Asks about what the file doesn't settle, showing its first rows as Spendz reads them.
struct StatementQuestionsView: View {
    @State var statement: Statement
    let purpose: StatementPurpose
    let existing: [Payment]
    let onFinish: () -> Void

    @Environment(\.currency) private var currency

    var body: some View {
        let sample = statement.rows.prefix(50).compactMap(statement.transaction).prefix(5)

        Form {
            if statement.doubts.contains(.dateOrder) {
                Section {
                    Picker("Dates are written", selection: $statement.layout.dateOrder) {
                        Text("Day first").tag(DateOrder.dayFirst)
                        Text("Month first").tag(DateOrder.monthFirst)
                    }
                } footer: {
                    if let date = statement.rows.first?.cell(statement.layout.dateColumn) {
                        Text("The dates look like \(date), which could be read either way.")
                    }
                }
            }
            if statement.doubts.contains(.columns) {
                Section {
                    columnPicker("Paid to", selection: $statement.layout.descriptionColumn)
                    columnPicker("Money out", selection: $statement.layout.amountColumn)
                    Picker("Money in", selection: $statement.layout.moneyInColumn) {
                        Text("Same column").tag(nil as Int?)
                        ForEach(columns, id: \.self) { Text(title(of: $0)).tag($0 as Int?) }
                    }
                } footer: {
                    Text("Spendz couldn't tell which column is which.")
                }
            }
            if statement.doubts.contains(.moneyOut) || (statement.doubts.contains(.columns) && statement.layout.moneyInColumn == nil) {
                Section {
                    Picker("Money out is written", selection: $statement.layout.moneyOut) {
                        Text("With a minus").tag(StatementLayout.MoneyOut.negative)
                        Text("Without a minus").tag(StatementLayout.MoneyOut.positive)
                    }
                }
            }
            Section {
                ForEach(Array(sample.enumerated()), id: \.offset) { _, transaction in
                    row(transaction)
                }
                if sample.isEmpty {
                    Text("No rows can be read this way.")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("First rows")
            } footer: {
                Text("Check that these look right before you continue.")
            }
            Section {
                NavigationLink(purpose == .findPayments ? "Find payments" : "Check payments") {
                    StatementResultsView(statement: statement, purpose: purpose, existing: existing, onFinish: onFinish)
                }
                .disabled(sample.isEmpty)
            }
        }
        .screenBackground()
        .navigationTitle("Check the statement")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.statementQuestions)
    }

    private func row(_ transaction: Statement.Transaction) -> some View {
        LabeledContent {
            Text(abs(transaction.amountOut), format: .money(in: currency))
                .monospacedDigit()
            Text(transaction.amountOut > 0 ? "Money out" : "Money in")
        } label: {
            Text(transaction.description)
                .lineLimit(1)
            Text(transaction.date, format: .dateTime.day().month(.wide).year())
        }
        .accessibilityElement(children: .combine)
    }

    private var columns: [Int] {
        let width = statement.rows.map(\.count).max() ?? 0
        return (0..<width).filter { column in
            column != statement.layout.dateColumn && statement.rows.contains { !$0.cell(column).isEmpty }
        }
    }

    private func columnPicker(_ title: LocalizedStringKey, selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            ForEach(columns, id: \.self) { Text(self.title(of: $0)) }
        }
    }

    /// The column's heading, or its first value when there is none.
    private func title(of column: Int) -> String {
        let heading = statement.headings.cell(column)
        let example = statement.rows.lazy.map { $0.cell(column) }.first { !$0.isEmpty } ?? ""
        return heading.isEmpty ? String(example.prefix(24)) : heading.capitalized
    }
}
