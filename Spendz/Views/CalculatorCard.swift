import SwiftUI

/// Opens the calculator from Home.
struct CalculatorCard: View {
    let today: Date

    var body: some View {
        NavigationLink {
            CalculatorView(today: today)
        } label: {
            HStack(spacing: 12) {
                IconTile(systemImage: "plus.forwardslash.minus", color: .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calculator")
                        .font(.headline)
                    Text("Can I afford this?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .font(.footnote.bold())
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.card)
    }
}
