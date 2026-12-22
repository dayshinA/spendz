import SwiftUI

/// A titled card on the dashboard, with a button that opens the tab holding the full version.
struct DashboardSection<Content: View>: View {
    private let title: LocalizedStringKey
    private let seeAll: () -> Void
    private let content: Content

    init(_ title: LocalizedStringKey, seeAll: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.seeAll = seeAll
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("See all", action: seeAll)
                    .font(.subheadline.weight(.semibold))
            }
            VStack(alignment: .leading, spacing: 16) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}
