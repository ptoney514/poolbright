import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var isShowingSplash = true
    @State private var networkMonitor = NetworkMonitor.shared

    var body: some View {
        ZStack {
            switch appState.rootFlow {
            case .onboarding:
                OnboardingFlowView(appState: appState)
            case .authentication:
                AuthEntryView()
            case .main:
                MainTabView()
            }

            if isShowingSplash {
                SplashScreenView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            // Sync auth gate with persisted session so existing installs
            // with a valid token skip the sign-in screen.
            if !appState.hasAuthenticated && AuthManager.shared.isAuthenticated {
                appState.hasAuthenticated = true
            }

            guard isShowingSplash else { return }
            try? await Task.sleep(nanoseconds: 1_700_000_000)
            withAnimation(.easeOut(duration: 0.45)) {
                isShowingSplash = false
            }
        }
        .onChange(of: AuthManager.shared.isAuthenticated) { _, isAuth in
            ObservabilityService.shared.setUserContext(
                userId: AuthManager.shared.currentUserId,
                isGuest: AuthManager.shared.isGuestMode
            )
            if !isAuth {
                appState.currentPool = nil
                appState.hasAuthenticated = false
            }
        }
        .onChange(of: networkMonitor.isConnected) { _, isConnected in
            SyncManager.shared.refreshSyncStatus(modelContext: modelContext)
            guard isConnected else { return }
            Task {
                await SyncManager.shared.syncPendingMutations(modelContext: modelContext)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            SyncManager.shared.refreshSyncStatus(modelContext: modelContext)
            Task {
                await SyncManager.shared.syncPendingMutations(modelContext: modelContext)
            }
        }
        .onAppear {
            ObservabilityService.shared.setUserContext(
                userId: AuthManager.shared.currentUserId,
                isGuest: AuthManager.shared.isGuestMode
            )
            SyncManager.shared.refreshSyncStatus(modelContext: modelContext)
            Task {
                await SyncManager.shared.syncPendingMutations(modelContext: modelContext)
                await CloudHydrationService.shared.hydrateIfNeeded(
                    modelContext: modelContext,
                    userId: AuthManager.shared.currentUserId
                )
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
