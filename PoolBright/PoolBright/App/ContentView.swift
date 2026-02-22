import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @State private var isShowingSplash = true

    var body: some View {
        ZStack {
            if !appState.hasAuthenticated {
                SignInView()
            } else if appState.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingFlowView(appState: appState)
            }

            if isShowingSplash {
                SplashScreenView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            guard isShowingSplash else { return }
            try? await Task.sleep(nanoseconds: 1_700_000_000)
            withAnimation(.easeOut(duration: 0.45)) {
                isShowingSplash = false
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
