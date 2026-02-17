import SwiftUI

enum Tab: String, CaseIterable {
    case home
    case test
    case history
    case pool
}

@MainActor
@Observable
final class AppState {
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
}
