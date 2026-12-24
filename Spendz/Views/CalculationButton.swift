import SwiftUI

/// A small ⓘ that opens how a figure is worked out.
struct CalculationButton: View {
    @State private var isShown = false
    /// Adds the words, where there is room for them.
    var showsTitle = false
    /// Only worked out once the sheet opens.
    let calculation: () -> Calculation?

    var body: some View {
        Button { isShown = true } label: {
            Group {
                if showsTitle {
                    // Not a Label, as a list gives its icon a wide column.
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle")
                            .accessibilityHidden(true)
                        Text("How is this calculated?")
                    }
                    .font(.footnote.weight(.medium))
                } else {
                    Image(systemName: "info.circle")
                        .font(.subheadline)
                        .accessibilityLabel("How is this calculated?")
                }
            }
            // Easier to tap without taking up more room.
            .padding(12)
            .contentShape(.rect)
            .padding(-12)
        }
        // Keeps the rest of a list row from setting it off.
        .buttonStyle(.borderless)
        .sheet(isPresented: $isShown) {
            if let calculation = calculation() {
                CalculationView(calculation: calculation)
                    .fontDesign(.rounded)
                    // A sheet takes on the look of what it opens from, such as Home's white text.
                    .foregroundStyle(Color.primary)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .textCase(nil)
            }
        }
    }
}

extension View {
    /// Adds a small button after a figure or heading that says how it is worked out.
    func explained(by calculation: @autoclosure @escaping () -> Calculation?) -> some View {
        HStack(spacing: 8) {
            self.accessibilityElement(children: .combine)
            CalculationButton(calculation: calculation)
        }
    }
}
