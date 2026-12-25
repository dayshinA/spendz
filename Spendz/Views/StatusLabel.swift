import SwiftUI

/// A line that says whether the money is enough: a green tick, or an orange warning.
struct StatusLabel: View {
    enum Status {
        case good, warning
    }

    let status: Status
    let text: LocalizedStringKey

    init(_ status: Status, _ text: LocalizedStringKey) {
        self.status = status
        self.text = text
    }

    var body: some View {
        switch status {
        case .good:
            Label(text, systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .warning:
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
        }
    }
}
