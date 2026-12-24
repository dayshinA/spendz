import SwiftUI

/// A titled part of the dashboard, with a button for the tab holding the full version, if there is one.
struct DashboardSection<Content: View>: View {
    private let title: LocalizedStringKey
    private let seeAll: (() -> Void)?
    private let content: Content

    init(_ title: LocalizedStringKey, seeAll: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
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
                if let seeAll {
                    Button("See all", action: seeAll)
                        .font(.subheadline.weight(.semibold))
                }
            }
            content
        }
    }
}
