import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            HomeView(appState: appState)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(Tab.home)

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
            .tabItem {
                Label("Test", systemImage: "bubble.left.and.bubble.right.fill")
            }
            .tag(Tab.test)

            NavigationStack {
                if let pool = appState.currentPool {
                    HistoryView(vm: HistoryViewModel(pool: pool))
                } else {
                    EmptyStateView(
                        icon: "clock.fill",
                        title: "No History Yet",
                        message: "Your past readings will appear here."
                    )
                }
            }
            .tabItem {
                Label("History", systemImage: "clock.fill")
            }
            .tag(Tab.history)

            PoolProfileView(appState: appState)
                .tabItem {
                    Label("Pool", systemImage: "water.waves")
                }
                .tag(Tab.pool)
        }
        .tint(Theme.Colors.poolTeal)
    }
}

#Preview {
    MainTabView()
        .environment(AppState())
        .modelContainer(for: [Pool.self, Reading.self, MutationRecord.self])
}
