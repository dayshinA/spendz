import SwiftUI

/// The app's own tab bar. Smaller than the system's, whose size can't be changed, and only icons while shrunk.
struct SpendzTabBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(GuidedTour.self) private var tour: GuidedTour?
    @Binding var selectedTab: AppTab
    let isShrunk: Bool
    /// Runs when the open tab is tapped again.
    let onReselect: () -> Void

    @Namespace private var selection

    static let height: CGFloat = 58

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                button(for: tab)
            }
        }
        .padding(4)
        .modifier(BarBackground())
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: isShrunk)
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: selectedTab)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
        .accessibilityIdentifier("Tab bar")
    }

    private func button(for tab: AppTab) -> some View {
        let isSelected = tab == selectedTab
        return Button {
            if isSelected { onReselect() } else { selectedTab = tab }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: tab.systemImage)
                    .font(.system(size: 20))
                    .frame(height: 24)
                if !isShrunk {
                    Text(tab.title)
                        .font(.system(size: 11, weight: .medium))
                        .fixedSize()
                        .transition(.opacity)
                }
            }
            .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            .frame(width: isShrunk ? 56 : 76, height: isShrunk ? 40 : Self.height - 8)
            .background {
                if isSelected {
                    Capsule()
                        .fill(.primary.opacity(0.09))
                        .matchedGeometryEffect(id: "selection", in: selection)
                }
            }
            // Reaches the edge of the bar, so that the shrunk icons are still easy to tap.
            .padding(.vertical, 4)
            .contentShape(.rect)
            .padding(.vertical, -4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(tab.title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        // The text stays small like the system's, so holding a tab shows it large for people who use large text.
        .accessibilityShowsLargeContentViewer {
            Label { Text(tab.title) } icon: { Image(systemName: tab.systemImage) }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            if let step = tab.tourStep { tour?.frames[step] = frame }
        }
        // The system's bar takes over on wide screens, and the tour then has to look there.
        .onDisappear {
            if let step = tab.tourStep { tour?.frames[step] = nil }
        }
    }
}

private struct BarBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content
                .background(.regularMaterial, in: .capsule)
                .overlay { Capsule().strokeBorder(.primary.opacity(0.08)) }
                .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        }
    }
}

#Preview {
    @Previewable @State var tab = AppTab.home
    @Previewable @State var isShrunk = false
    VStack(spacing: 40) {
        Toggle("Shrunk", isOn: $isShrunk)
        SpendzTabBar(selectedTab: $tab, isShrunk: isShrunk, onReselect: {})
    }
    .padding()
}
