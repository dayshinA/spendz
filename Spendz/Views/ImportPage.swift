import SwiftUI

/// The first screen of an import: what it does, a button to choose what to read, and any problem reading it.
struct ImportPage<Notes: View>: View {
    let systemImage: String
    let heading: LocalizedStringResource
    let explanation: LocalizedStringResource
    let button: LocalizedStringResource
    /// What to say while reading. Nil when it isn't.
    let reading: LocalizedStringResource?
    let problem: LocalizedStringResource?
    let action: () -> Void
    @ViewBuilder let notes: Notes

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                IconTile(systemImage: systemImage, color: .balanceTop, size: 72)
                VStack(spacing: 8) {
                    Text(heading)
                        .font(.title2.bold())
                    Text(explanation)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                Button(action: action) {
                    Text(button)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.balanceTop)
                .disabled(reading != nil)
                if let reading {
                    ProgressView { Text(reading) }
                }
                if let problem {
                    Label {
                        Text(problem)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .foregroundStyle(.red)
                }
                VStack(alignment: .leading, spacing: 12) { notes }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .background(.canvas)
    }
}
