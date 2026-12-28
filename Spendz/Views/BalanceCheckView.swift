import SwiftData
import SwiftUI

/// Opened from a balance notification: the quick update, then where the user stands until payday.
struct BalanceCheckView: View {
    @Environment(\.dismiss) private var dismiss
    let today: Date

    var body: some View {
        NavigationStack {
            AccountBalancesView(today: today)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    NavigationLink {
                        WhereYouStandView(today: today, onDone: { dismiss() })
                    } label: {
                        Text("See where you stand")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    // The accent colour is too light behind white text in dark mode.
                    .tint(.balanceTop)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(.canvas)
                }
        }
    }
}

#Preview {
    BalanceCheckView(today: .now)
        .modelContainer(for: SpendzStore.models, inMemory: true)
}
