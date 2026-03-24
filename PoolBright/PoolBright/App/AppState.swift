import SwiftUI

enum RootAppFlow {
    case onboarding
    case authentication
    case main
}

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case test
    case more

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "Home"
        case .test: "Test"
        case .more: "More"
        }
    }

    var iconName: String {
        switch self {
        case .home: "house"
        case .test: "testtube.2"
        case .more: "ellipsis.circle"
        }
    }

    var selectedIconName: String {
        switch self {
        case .home: "house.fill"
        case .test: "testtube.2"
        case .more: "ellipsis.circle.fill"
        }
    }
}

@MainActor
@Observable
final class AppState {
    // NOTE: @AppStorage cannot be used inside @Observable classes. @AppStorage is a
    // property wrapper designed for SwiftUI views and ObservableObject. With @Observable,
    // the macro generates its own storage/observation tracking that conflicts with
    // @AppStorage. The access/withMutation pattern is the correct approach for
    // UserDefaults-backed properties in @Observable classes.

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

    var selectedTab: AppTab = .home
    var currentPool: Pool?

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
