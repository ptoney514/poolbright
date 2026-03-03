import SwiftUI

enum RootAppFlow {
    case onboarding
    case authentication
    case main
}

enum Tab: String, CaseIterable, Identifiable {
    case home
    case test
    case insights
    case myPools

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "Home"
        case .test: "Test"
        case .insights: "Insights"
        case .myPools: "My Pools"
        }
    }

    var iconName: String {
        switch self {
        case .home: "house"
        case .test: "testtube.2"
        case .insights: "chart.line.uptrend.xyaxis"
        case .myPools: "square.stack.3d.down.forward"
        }
    }

    var selectedIconName: String {
        switch self {
        case .home: "house.fill"
        case .test: "testtube.2"
        case .insights: "chart.line.uptrend.xyaxis"
        case .myPools: "square.stack.3d.down.forward.fill"
        }
    }
}

@MainActor
@Observable
final class AppState {
    var hasAuthenticated: Bool {
        get {
            access(keyPath: \.hasAuthenticated)
            return UserDefaults.standard.bool(forKey: "hasAuthenticated")
        }
        set {
            withMutation(keyPath: \.hasAuthenticated) {
                UserDefaults.standard.set(newValue, forKey: "hasAuthenticated")
            }
        }
    }

    var hasCompletedOnboarding: Bool {
        get {
            access(keyPath: \.hasCompletedOnboarding)
            return UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        }
        set {
            withMutation(keyPath: \.hasCompletedOnboarding) {
                UserDefaults.standard.set(newValue, forKey: "hasCompletedOnboarding")
            }
        }
    }

    var selectedTab: Tab = .home
    var currentPool: Pool?
    var themeVariant: ThemeVariant {
        get {
            access(keyPath: \.themeVariant)
            return ThemeVariant.current
        }
        set {
            withMutation(keyPath: \.themeVariant) {
                ThemeVariant.current = newValue
            }
        }
    }

    var rootFlow: RootAppFlow {
        if !hasCompletedOnboarding {
            return .onboarding
        }
        if !hasAuthenticated {
            return .authentication
        }
        return .main
    }
}
