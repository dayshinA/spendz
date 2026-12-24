import SwiftUI

/// The companies on a statement that match no payment. Picking one says it is this payment, and goes back.
struct StatementNamesView: View {
    let payment: Payment
    let charges: [StatementCheck.Charge]
    let onPick: (String) -> Void

    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    var body: some View {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = charges
            .filter { text.isEmpty || $0.name.localizedStandardContains(text) }
            // The closest amount is the likeliest.
            .sorted { abs($0.amount - payment.amount) < abs($1.amount - payment.amount) }

        List {
            Section {
                ForEach(matches, id: \.name) { charge in
                    Button {
                        onPick(charge.name)
                        dismiss()
                    } label: {
                        LabeledContent {
                            Text(charge.amount, format: .money(in: currency))
                                .monospacedDigit()
                        } label: {
                            Text(charge.name)
                            Text(charge.date, format: .dateTime.day().month(.wide))
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                if !matches.isEmpty {
                    Text("Which one is \(payment.name)?")
                        .textCase(nil)
                }
            }
        }
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView("No other names found", systemImage: "magnifyingglass")
            }
        }
        .searchable(text: $searchText)
        .screenBackground()
        .navigationTitle("Name on the statement")
        .navigationBarTitleDisplayMode(.inline)
        .screenGuide(.statementNames)
    }
}
