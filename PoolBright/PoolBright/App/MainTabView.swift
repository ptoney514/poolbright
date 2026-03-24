import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var homePath = NavigationPath()

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            Tab("Home", systemImage: "house.fill", value: .home) {
                NavigationStack(path: $homePath) {
                    HomeView(appState: appState, homePath: $homePath)
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(for: HomeRoute.self) { route in
                            switch route {
                            case .readingDetail(let reading):
                                Text("Reading: \(reading.dateFormatted)")
                            case .chemicalDetail(let chemType):
                                if let pool = appState.currentPool {
                                    ChemicalDetailView(
                                        chemicalType: chemType,
                                        pool: pool,
                                        modelContext: modelContext
                                    )
                                }
                            }
                        }
                }
            }

            Tab("Test", systemImage: "testtube.2", value: .test) {
                NavigationStack {
                    if let pool = appState.currentPool {
                        TestChatView(vm: TestChatViewModel(pool: pool, modelContext: modelContext))
                    } else {
                        EmptyStateView(
                            icon: "bubble.left.and.bubble.right.fill",
                            title: "No Pool Yet",
                            message: "Set up your pool first to start testing."
                        )
                    }
                }
            }

            Tab("More", systemImage: "ellipsis.circle.fill", value: .more) {
                NavigationStack {
                    MoreView(appState: appState)
                }
            }
        }
        .tint(Theme.Colors.poolTeal)
        .onChange(of: appState.selectedTab) {
            HapticManager.selection()
        }
        .task {
            if appState.currentPool == nil {
                let userId = AuthManager.shared.currentUserId
                let descriptor = FetchDescriptor<Pool>(
                    sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
                )
                let allPools = (try? modelContext.fetch(descriptor)) ?? []
                if let pool = allPools.first(where: { $0.userId == userId }) {
                    appState.currentPool = pool
                }
            }
        }
    }
}

#Preview("Tab Bar") {
    let appState = AppState()

    return MainTabView()
        .environment(appState)
        .modelContainer(
            for: [
                Pool.self,
                Reading.self,
                MutationRecord.self,
                ChemicalLog.self,
                PoolNote.self,
                TreatmentMission.self,
                TreatmentMissionEvent.self
            ],
            inMemory: true
        )
}
