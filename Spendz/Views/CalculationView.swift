import SwiftUI

/// Shows how a figure is worked out, line by line, with what is left out below.
struct CalculationView: View {
    @Environment(\.currency) private var currency
    @Environment(\.dismiss) private var dismiss
    let calculation: Calculation

    /// The secondary colour is hard to read on a sheet in dark mode.
    private static let quiet = Color.primary.opacity(0.7)

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(calculation.title)
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text(calculation.summary)
                            .foregroundStyle(Self.quiet)
                    }
                }
                .listRowBackground(Color.clear)
                if !calculation.lines.isEmpty {
                    Section { rows(calculation.lines) }
                }
                if !calculation.results.isEmpty {
                    Section { rows(calculation.results).bold() }
                }
                if !calculation.notes.isEmpty {
                    Section("Good to know") {
                        ForEach(calculation.notes.indices, id: \.self) { Text(calculation.notes[$0]) }
                            .font(.subheadline)
                    }
                }
            }
            .monospacedDigit()
            .listSectionSpacing(.compact)
            .screenBackground()
            .navigationTitle("How is this calculated?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func rows(_ lines: [Calculation.Line]) -> some View {
        ForEach(lines.indices, id: \.self) { index in
            LabeledContent {
                value(lines[index].value)
                    .foregroundStyle(.primary)
            } label: {
                Text(lines[index].label)
                if let detail = lines[index].detail {
                    Text(detail)
                        .font(.subheadline)
                        .fontWeight(.regular)
                        .foregroundStyle(Self.quiet)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func value(_ value: Calculation.Value) -> Text {
        switch value {
        case .money(let amount): Text(amount, format: .money(in: currency))
        case .share(let share): Text(share, format: .percent.precision(.fractionLength(0)))
        case .months(let months): Text("^[\(months) month](inflect: true)")
        }
    }
}

#Preview {
    CalculationView(calculation: .cost(name: "Netflix", amount: 12.99, frequency: .weekly, currency: .pound))
}
