import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var homePath = NavigationPath()
    @State private var testViewModel: TestChatViewModel?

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
                    if let vm = testViewModel {
                        TestChatView(vm: vm)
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
            if let pool = appState.currentPool, testViewModel == nil {
                let vm = TestChatViewModel(pool: pool)
                vm.configure(modelContext: modelContext)
                testViewModel = vm
            }
        }
        .onChange(of: appState.currentPool?.id) {
            if let pool = appState.currentPool {
                if let vm = testViewModel {
                    vm.updatePool(pool)
                } else {
                    let vm = TestChatViewModel(pool: pool)
                    vm.configure(modelContext: modelContext)
                    testViewModel = vm
                }
            } else {
                testViewModel = nil
            }
        }
    }
}

#Preview("Tab Bar") {
    let appState = AppState()

    return MainTabView()
        .environment(appState)
        .environment(AuthManager.shared)
        .environment(EntitlementManager.shared)
        .environment(SyncManager.shared)
        .environment(NetworkMonitor.shared)
        .environment(WeatherAutomationManager.shared)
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
