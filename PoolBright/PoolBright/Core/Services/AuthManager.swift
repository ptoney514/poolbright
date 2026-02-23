import Foundation

@MainActor
@Observable
final class AuthManager {
    static let shared = AuthManager()

    var isAuthenticated = false
    var isGuestMode = true
    var currentUserId = "guest"
    var currentUserEmail: String?
    var currentDisplayName: String?
    var isLoading = false
    var authError: String?

    private let tokenDefaultsKey = "auth.token"
    private let userIdDefaultsKey = "auth.userId"
    private let userEmailDefaultsKey = "auth.userEmail"
    private let userDisplayNameDefaultsKey = "auth.userDisplayName"

    private let defaults: UserDefaults
    private let apiClient: APIClient

    private init(
        defaults: UserDefaults = .standard,
        apiClient: APIClient = .shared
    ) {
        self.defaults = defaults
        self.apiClient = apiClient
        restoreSession()
    }

    func signInAsGuest() {
        clearError()
        persistSession(token: nil, user: nil)
        applyGuestState()
        Task {
            await apiClient.clearAuthToken()
        }
    }

    func signUp(email: String, password: String, displayName: String?) async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let response = try await apiClient.signUp(
                email: email,
                password: password,
                displayName: displayName
            )
            await applyAuthenticatedState(response: response)
        } catch {
            setError(error)
            throw error
        }
    }

    func login(email: String, password: String) async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let response = try await apiClient.login(email: email, password: password)
            await applyAuthenticatedState(response: response)
        } catch {
            setError(error)
            throw error
        }
    }

    func signInWithApple(
        appleUserId: String,
        identityToken: String,
        email: String?,
        displayName: String?
    ) async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let response = try await apiClient.signInWithApple(
                appleUserId: appleUserId,
                identityToken: identityToken,
                email: email,
                displayName: displayName
            )
            await applyAuthenticatedState(response: response)
        } catch {
            setError(error)
            throw error
        }
    }

    @discardableResult
    func requestPasswordReset(email: String) async throws -> String {
        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let response = try await apiClient.requestPasswordReset(email: email)
            return response.message
        } catch {
            setError(error)
            throw error
        }
    }

    func resetPassword(token: String, newPassword: String) async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let response = try await apiClient.resetPassword(token: token, newPassword: newPassword)
            await applyAuthenticatedState(response: response)
        } catch {
            setError(error)
            throw error
        }
    }

    func signOut() {
        clearError()
        persistSession(token: nil, user: nil)
        applyGuestState()
        Task {
            await apiClient.clearAuthToken()
        }
    }

    func deleteAccount() async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }
        do {
            try await apiClient.deleteAccount()
        } catch {
            setError(error)
            throw error
        }
        persistSession(token: nil, user: nil)
        applyGuestState()
        await apiClient.clearAuthToken()
    }

    func clearError() {
        authError = nil
    }

    private func applyGuestState() {
        isAuthenticated = false
        isGuestMode = true
        currentUserId = "guest"
        currentUserEmail = nil
        currentDisplayName = nil
    }

    private func restoreSession() {
        let token = defaults.string(forKey: tokenDefaultsKey)
        let userId = defaults.string(forKey: userIdDefaultsKey)

        guard let token, let userId, !token.isEmpty, !userId.isEmpty else {
            applyGuestState()
            return
        }

        isAuthenticated = true
        isGuestMode = false
        currentUserId = userId
        currentUserEmail = defaults.string(forKey: userEmailDefaultsKey)
        currentDisplayName = defaults.string(forKey: userDisplayNameDefaultsKey)

        Task {
            await apiClient.setAuthToken(token)
        }
    }

    private func persistSession(token: String?, user: APIUser?) {
        if let token, let user {
            defaults.set(token, forKey: tokenDefaultsKey)
            defaults.set(user.id, forKey: userIdDefaultsKey)
            defaults.set(user.email, forKey: userEmailDefaultsKey)
            defaults.set(user.displayName, forKey: userDisplayNameDefaultsKey)
            return
        }

        defaults.removeObject(forKey: tokenDefaultsKey)
        defaults.removeObject(forKey: userIdDefaultsKey)
        defaults.removeObject(forKey: userEmailDefaultsKey)
        defaults.removeObject(forKey: userDisplayNameDefaultsKey)
    }

    private func applyAuthenticatedState(response: AuthResponse) async {
        await apiClient.setAuthToken(response.token)
        persistSession(token: response.token, user: response.user)

        isAuthenticated = true
        isGuestMode = false
        currentUserId = response.user.id
        currentUserEmail = response.user.email
        currentDisplayName = response.user.displayName
        authError = nil
    }

    private func setError(_ error: Error) {
        if let apiError = error as? APIClient.APIError {
            authError = apiError.errorDescription
        } else {
            authError = error.localizedDescription
        }
    }
}
