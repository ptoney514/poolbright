import SwiftUI
import SwiftData
import UIKit

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var keyboardHeight: CGFloat = 0

    var body: some View {
        @Bindable var appState = appState
        let hideTabBarForKeyboard = appState.selectedTab == .test && keyboardHeight > 0

        ZStack(alignment: .bottom) {
            // Tab content (hidden default tab bar)
            TabView(selection: $appState.selectedTab) {
                HomeView(appState: appState)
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
                .tag(Tab.history)

                PoolProfileView(appState: appState)
                    .tag(Tab.pool)
            }
            .toolbarVisibility(.hidden, for: .tabBar)

            // Custom tab bar overlay
            if !hideTabBarForKeyboard {
                CustomTabBar(selectedTab: $appState.selectedTab, colorScheme: colorScheme)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: hideTabBarForKeyboard)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            keyboardHeight = keyboardHeight(from: notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardHeight = 0
        }
        .onChange(of: appState.selectedTab) {
            HapticManager.selection()
        }
        .task {
            if appState.currentPool == nil {
                let descriptor = FetchDescriptor<Pool>(
                    sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
                )
                if let pool = try? modelContext.fetch(descriptor).first {
                    appState.currentPool = pool
                }
            }
        }
    }

    private func keyboardHeight(from notification: Notification) -> CGFloat {
        guard
            let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
        else {
            return 0
        }
        let overlap = UIScreen.main.bounds.maxY - keyboardFrame.minY
        return max(0, overlap)
    }
}

// MARK: - Custom Tab Bar

private struct CustomTabBar: View {
    @Binding var selectedTab: Tab
    let colorScheme: ColorScheme

    private let tabs: [(Tab, String, String)] = [
        (.home, "house.fill", "Home"),
        (.test, "bubble.left.and.bubble.right.fill", "Test"),
        (.history, "clock.fill", "History"),
        (.pool, "drop.fill", "Pool"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.0) { tab, icon, label in
                tabButton(tab: tab, icon: icon, label: label)
            }
        }
        .padding(.horizontal, Theme.Spacing.xs)
        .padding(.top, Theme.Spacing.sm)
        .padding(.bottom, Theme.Spacing.xs)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Theme.Colors.adaptiveTextSecondary(colorScheme).opacity(0.15))
                        .frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func tabButton(tab: Tab, icon: String, label: String) -> some View {
        let isActive = selectedTab == tab

        return Button {
            withAnimation(Theme.Animations.snappy) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: Theme.Spacing.xxs) {
                ZStack {
                    if isActive {
                        Circle()
                            .fill(Theme.Colors.poolTeal.opacity(0.15))
                            .frame(width: 42, height: 42)
                    }

                    Image(systemName: icon)
                        .font(.system(size: 18, weight: isActive ? .semibold : .regular))
                        .foregroundStyle(isActive ? Theme.Colors.poolTeal : Theme.Colors.adaptiveTextSecondary(colorScheme))
                        .offset(y: isActive ? -2 : 0)
                }
                .frame(height: 42)

                Text(label)
                    .font(.system(size: 10, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? Theme.Colors.poolTeal : Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview {
    MainTabView()
        .environment(AppState())
        .modelContainer(for: [Pool.self, Reading.self, MutationRecord.self])
}
