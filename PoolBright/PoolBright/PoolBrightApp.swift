import SwiftUI
import SwiftData

@main
struct PoolBrightApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
        }
        .modelContainer(for: [Pool.self, Reading.self, MutationRecord.self, ChemicalLog.self, PoolNote.self])
    }
}
