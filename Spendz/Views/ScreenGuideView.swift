import SwiftData
import SwiftUI

/// Explains a screen's parts in a few short points.
struct ScreenGuideView: View {
    @Environment(\.dismiss) private var dismiss
    let guide: ScreenGuide
    /// Stops guides opening by themselves. Nil when the user asked for this one.
    let onStop: (() -> Void)?
    @State private var pointsHeight: CGFloat = 0
    @State private var buttonsHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(guide.title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                ForEach(guide.points) { point in
                    HStack(alignment: .top, spacing: 14) {
                        IconTile(systemImage: point.systemImage, color: .balanceTop)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(point.title)
                                .font(.headline)
                            Text(point.text)
                                .font(.subheadline)
                                // The secondary colour is hard to read on a sheet in dark mode.
                                .foregroundStyle(Color.primary.opacity(0.7))
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if onStop != nil {
                    Text("Tap ? at the top of the screen to see this again.")
                        .font(.footnote)
                        .foregroundStyle(Color.primary.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .padding(.top, 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pointsHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            buttons
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { buttonsHeight = $0 }
        }
        .background(.canvas)
        // As tall as the points, so that none is hidden below the fold.
        .presentationDetents(pointsHeight > 0 ? [.height(pointsHeight + buttonsHeight)] : [.medium])
        .presentationDragIndicator(.visible)
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            Button { dismiss() } label: {
                Text("Got it")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            // The accent colour is too light behind white text in dark mode.
            .tint(.balanceTop)
            if let onStop {
                Button("Stop explaining new screens") {
                    onStop()
                    dismiss()
                }
                .font(.subheadline)
                .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(.canvas)
    }
}

extension View {
    /// Explains the screen the first time it opens, and adds a ? button to its bar to see that again.
    func screenGuide(_ guide: ScreenGuide) -> some View {
        modifier(ShowsScreenGuide(guide: guide))
    }
}

private struct ShowsScreenGuide: ViewModifier {
    /// Optional, as previews have no tour.
    @Environment(GuidedTour.self) private var tour: GuidedTour?
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [Profile]
    @State private var isShown = false
    /// Whether the guide opened by itself.
    @State private var isFirstTime = false
    let guide: ScreenGuide

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("About this screen", systemImage: "questionmark.circle") {
                        isFirstTime = false
                        isShown = true
                    }
                }
            }
            .sheet(isPresented: $isShown) {
                ScreenGuideView(guide: guide, onStop: isFirstTime ? { markSeen(ScreenGuide.allCases) } : nil)
                    .fontDesign(.rounded)
            }
            .task { await showFirstTime() }
    }

    private func showFirstTime() async {
        #if DEBUG
        // UI tests of other things turn the guides off, as they would cover the screens.
        if UserDefaults.standard.bool(forKey: "skipGuides") { return }
        #endif
        guard isUnseen else { return }
        // Lets the screen itself be seen first.
        try? await Task.sleep(for: .milliseconds(600))
        guard !Task.isCancelled, isUnseen else { return }
        isFirstTime = true
        isShown = true
        markSeen([guide])
    }

    /// The tour opens a tab too, but explains it by itself.
    private var isUnseen: Bool {
        guard tour?.step == nil, let profile = profiles.first else { return false }
        return !profile.seenGuides.contains(guide.rawValue)
    }

    private func markSeen(_ guides: [ScreenGuide]) {
        guard let profile = profiles.first else { return }
        profile.seenGuides = Array(Set(profile.seenGuides).union(guides.map(\.rawValue)))
        profile.updatedAt = .now
        // If this fails, a guide is only shown once more.
        try? modelContext.save()
    }
}
