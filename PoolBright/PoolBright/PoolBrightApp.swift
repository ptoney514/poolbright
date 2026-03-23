import SwiftUI
import SwiftData

@main
struct PoolBrightApp: App {
    @State private var appState = AppState()

    static var isUITestMode: Bool {
        CommandLine.arguments.contains("-UITestMode")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .task {
                    if Self.isUITestMode {
                        configureForUITests()
                    }
                    ObservabilityService.shared.start()
                    ObservabilityService.shared.setUserContext(
                        userId: AuthManager.shared.currentUserId,
                        isGuest: AuthManager.shared.isGuestMode
                    )
                    EntitlementManager.shared.start()
                }
                .onAppear {
                    ThemeVariant.current = appState.themeVariant
                }
                .onChange(of: appState.themeVariant) { _, newVariant in
                    ThemeVariant.current = newVariant
                }
        }
        .modelContainer(
            for: [
                Pool.self,
                Reading.self,
                MutationRecord.self,
                ChemicalLog.self,
                PoolNote.self,
                TreatmentMission.self,
                TreatmentMissionEvent.self
            ]
        )
    }

    @MainActor
    private func configureForUITests() {
        // Reset UserDefaults so prior test state doesn't leak
        UserDefaults.standard.removeObject(forKey: "hasCompletedOnboarding")
        UserDefaults.standard.removeObject(forKey: "hasAuthenticated")

        let skipOnboarding = !CommandLine.arguments.contains("-UITestOnboarding")
        let skipAuth = !CommandLine.arguments.contains("-UITestShowAuth")

        if skipOnboarding {
            appState.hasCompletedOnboarding = true
        }
        if skipAuth {
            appState.hasAuthenticated = true
            AuthManager.shared.signInAsGuest()
        }
    }
}
