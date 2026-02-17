import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        if appState.hasCompletedOnboarding {
            MainTabView()
        } else {
            OnboardingFlowView(appState: appState)
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
