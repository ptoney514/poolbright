import Foundation

@MainActor
@Observable
final class AuthManager {
    static let shared = AuthManager()

    var isAuthenticated = false
    var isGuestMode = true
    var currentUserId = "guest"

    private init() {}

    func signInAsGuest() {
        isAuthenticated = false
        isGuestMode = true
        currentUserId = "guest"
    }

    func signOut() {
        isAuthenticated = false
        isGuestMode = true
        currentUserId = "guest"
    }
}
