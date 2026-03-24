import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var isShowingSplash = true
    @Environment(NetworkMonitor.self) private var networkMonitor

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
            if PoolBrightApp.isUITestMode {
                withAnimation { isShowingSplash = false }
                return
            }
            try? await Task.sleep(for: .seconds(1.7))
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
        .task {
            ObservabilityService.shared.setUserContext(
                userId: AuthManager.shared.currentUserId,
                isGuest: AuthManager.shared.isGuestMode
            )
            SyncManager.shared.refreshSyncStatus(modelContext: modelContext)
            if PoolBrightApp.isUITestMode {
                seedUITestDataIfNeeded()
            }
            await SyncManager.shared.syncPendingMutations(modelContext: modelContext)
            await CloudHydrationService.shared.hydrateIfNeeded(
                modelContext: modelContext,
                userId: AuthManager.shared.currentUserId
            )
        }
    }

    @MainActor
    private func seedUITestDataIfNeeded() {
        let descriptor = FetchDescriptor<Pool>()
        guard (try? modelContext.fetch(descriptor))?.isEmpty == true else { return }

        let pool = Pool(
            name: "Backyard Pool",
            volumeGallons: 15_000,
            poolType: "inground",
            surfaceType: .plaster,
            sanitizerType: .chlorine,
            locationZip: "75001",
            locationCity: "Dallas",
            locationState: "TX",
            locationLat: 32.78,
            locationLon: -96.80
        )
        modelContext.insert(pool)

        let calendar = Calendar.current
        let readingData: [(days: Int, fc: Double, ph: Double, ta: Double, cya: Double)] = [
            (14, 3.0, 7.4, 100.0, 40.0),
            (10, 4.0, 7.5, 95.0, 42.0),
            (7, 2.5, 7.3, 110.0, 38.0),
            (3, 5.0, 7.6, 90.0, 45.0),
            (0, 3.5, 7.4, 100.0, 40.0),
        ]

        for data in readingData {
            let date = calendar.date(byAdding: .day, value: -data.days, to: Date()) ?? Date()
            let reading = Reading(
                pool: pool,
                fc: data.fc,
                ph: data.ph,
                ta: data.ta,
                cya: data.cya,
                createdAt: date
            )
            modelContext.insert(reading)
        }

        try? modelContext.save()
        appState.currentPool = pool
    }
}

#Preview {
    ContentView()
        .environment(AppState())
        .environment(AuthManager.shared)
        .environment(EntitlementManager.shared)
        .environment(SyncManager.shared)
        .environment(NetworkMonitor.shared)
        .environment(WeatherAutomationManager.shared)
}
