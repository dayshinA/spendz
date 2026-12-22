import SwiftData
import SwiftUI

/// The first-start setup until there is a profile, then the app.
struct ContentView: View {
    @Query private var profiles: [Profile]

    var body: some View {
        Group {
            if profiles.isEmpty {
                WelcomeView()
            } else {
                RootView()
            }
        }
        .fontDesign(.rounded)
    }
}
