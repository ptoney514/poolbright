import SwiftUI
import SwiftData

@main
struct PoolBrightApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .task {
                    ObservabilityService.shared.start()
                    ObservabilityService.shared.setUserContext(
                        userId: AuthManager.shared.currentUserId,
                        isGuest: AuthManager.shared.isGuestMode
                    )
                    EntitlementManager.shared.start()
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
}
