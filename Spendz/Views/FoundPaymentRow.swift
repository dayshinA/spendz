import SwiftUI

/// A payment found in a statement, with a tick for adding it. Tapping the rest of the row corrects it.
/// Two buttons rather than a link, which VoiceOver would merge with the tick.
struct FoundPaymentRow: View {
    @Environment(\.currency) private var currency
    @Binding var payment: FoundPayment
    let onCorrect: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Toggle(isOn: $payment.isSelected) {
                Text("Add \(payment.name)")
            }
            .toggleStyle(.tick)
            Button(action: onCorrect) { details }
                .buttonStyle(.plain)
                .accessibilityHint("Corrects the payment")
        }
    }

    private var details: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.name)
                    .font(.headline)
                Group {
                    if payment.isAlreadyAdded {
                        Text("Already in Spendz")
                    } else {
                        Text("Seen \(payment.timesSeen) times")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 2) {
                Text(payment.amount, format: .money(in: currency))
                    .font(.headline)
                    .monospacedDigit()
                Text(payment.frequency.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }
}

/// A round tick. Borderless, so that the rest of the list row stays tappable.
private struct TickToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            Label {
                configuration.label
            } icon: {
                Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
            }
            .labelStyle(.iconOnly)
            .font(.title2)
            .foregroundStyle(configuration.isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            .frame(minWidth: 32, minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

private extension ToggleStyle where Self == TickToggleStyle {
    static var tick: TickToggleStyle { TickToggleStyle() }
}
