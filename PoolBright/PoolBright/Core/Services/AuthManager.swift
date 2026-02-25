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
    var hasManualCompAccess = false
    var manualCompReason: String?
    var manualCompExpiresAt: Date?
    var isLoading = false
    var authError: String?

    private let tokenDefaultsKey = "auth.token"
    private let userIdDefaultsKey = "auth.userId"
    private let userEmailDefaultsKey = "auth.userEmail"
    private let userDisplayNameDefaultsKey = "auth.userDisplayName"
    private let manualCompDefaultsKey = "auth.manualComp"
    private let manualCompReasonDefaultsKey = "auth.manualCompReason"
    private let manualCompExpiresAtDefaultsKey = "auth.manualCompExpiresAt"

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
            await EntitlementManager.shared.refreshEntitlements()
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
            try await applyAuthenticatedState(response: response)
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
            try await applyAuthenticatedState(response: response)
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
            try await applyAuthenticatedState(response: response)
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
            try await applyAuthenticatedState(response: response)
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
            await EntitlementManager.shared.refreshEntitlements()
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
        await EntitlementManager.shared.refreshEntitlements()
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
        hasManualCompAccess = false
        manualCompReason = nil
        manualCompExpiresAt = nil
    }

    private func restoreSession() {
        let token = readSessionToken()
        let userId = defaults.string(forKey: userIdDefaultsKey)

        guard let token, let userId, !userId.isEmpty else {
            clearPersistedSession()
            applyGuestState()
            return
        }

        isAuthenticated = true
        isGuestMode = false
        currentUserId = userId
        currentUserEmail = defaults.string(forKey: userEmailDefaultsKey)
        currentDisplayName = defaults.string(forKey: userDisplayNameDefaultsKey)
        hasManualCompAccess = defaults.bool(forKey: manualCompDefaultsKey)
        manualCompReason = defaults.string(forKey: manualCompReasonDefaultsKey)
        manualCompExpiresAt = defaults.object(forKey: manualCompExpiresAtDefaultsKey) as? Date

        Task {
            await apiClient.setAuthToken(token)
            await EntitlementManager.shared.refreshEntitlements()
        }
    }

    @discardableResult
    private func persistSession(token: String?, user: APIUser?) -> Bool {
        if let token, let user {
            defaults.removeObject(forKey: tokenDefaultsKey)
            guard KeychainTokenStore.saveToken(token) else {
                clearPersistedSession()
                return false
            }
            defaults.set(user.id, forKey: userIdDefaultsKey)
            defaults.set(user.email, forKey: userEmailDefaultsKey)
            defaults.set(user.displayName, forKey: userDisplayNameDefaultsKey)
            setManualCompEntitlement(
                isEnabled: user.manualComp ?? false,
                reason: user.manualCompReason,
                expiresAt: user.manualCompExpiresAt
            )
            return true
        }

        clearPersistedSession()
        return true
    }

    private func readSessionToken() -> String? {
        if let token = KeychainTokenStore.readToken() {
            if defaults.string(forKey: tokenDefaultsKey) != nil {
                defaults.removeObject(forKey: tokenDefaultsKey)
            }
            return token
        }

        guard let legacyToken = defaults.string(forKey: tokenDefaultsKey), !legacyToken.isEmpty else {
            return nil
        }

        if KeychainTokenStore.saveToken(legacyToken) {
            defaults.removeObject(forKey: tokenDefaultsKey)
            return legacyToken
        }

        // Keychain-only hardening: legacy UserDefaults token is not used when migration fails.
        defaults.removeObject(forKey: tokenDefaultsKey)
        return nil
    }

    private func applyAuthenticatedState(response: AuthResponse) async throws {
        await apiClient.setAuthToken(response.token)
        guard persistSession(token: response.token, user: response.user) else {
            await apiClient.clearAuthToken()
            applyGuestState()
            throw SessionPersistenceError.keychainSaveFailed
        }

        isAuthenticated = true
        isGuestMode = false
        currentUserId = response.user.id
        currentUserEmail = response.user.email
        currentDisplayName = response.user.displayName
        setManualCompEntitlement(
            isEnabled: response.user.manualComp ?? false,
            reason: response.user.manualCompReason,
            expiresAt: response.user.manualCompExpiresAt
        )
        authError = nil
        await EntitlementManager.shared.refreshEntitlements()
    }

    private func clearPersistedSession() {
        KeychainTokenStore.deleteToken()
        defaults.removeObject(forKey: tokenDefaultsKey)
        defaults.removeObject(forKey: userIdDefaultsKey)
        defaults.removeObject(forKey: userEmailDefaultsKey)
        defaults.removeObject(forKey: userDisplayNameDefaultsKey)
        defaults.removeObject(forKey: manualCompDefaultsKey)
        defaults.removeObject(forKey: manualCompReasonDefaultsKey)
        defaults.removeObject(forKey: manualCompExpiresAtDefaultsKey)
    }

    func setManualCompEntitlement(isEnabled: Bool, reason: String?, expiresAt: Date?) {
        hasManualCompAccess = isEnabled
        manualCompReason = reason
        manualCompExpiresAt = expiresAt

        defaults.set(isEnabled, forKey: manualCompDefaultsKey)
        if let reason {
            defaults.set(reason, forKey: manualCompReasonDefaultsKey)
        } else {
            defaults.removeObject(forKey: manualCompReasonDefaultsKey)
        }
        if let expiresAt {
            defaults.set(expiresAt, forKey: manualCompExpiresAtDefaultsKey)
        } else {
            defaults.removeObject(forKey: manualCompExpiresAtDefaultsKey)
        }
    }

    private func setError(_ error: Error) {
        if let apiError = error as? APIClient.APIError {
            authError = apiError.errorDescription
        } else if let persistenceError = error as? SessionPersistenceError {
            authError = persistenceError.errorDescription
        } else {
            authError = error.localizedDescription
        }
    }
}

private extension AuthManager {
    enum SessionPersistenceError: LocalizedError {
        case keychainSaveFailed

        var errorDescription: String? {
            "Unable to securely store your session. Please try again."
        }
    }
}
