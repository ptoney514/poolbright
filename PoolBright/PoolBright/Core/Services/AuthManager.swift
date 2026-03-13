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

    // Legacy keys kept for cleanup during session reset.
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
        ObservabilityService.shared.track(AnalyticsEvent.guestContinue)
        let accessToken = KeychainTokenStore.readToken()
        let refreshToken = KeychainTokenStore.readRefreshToken()
        persistSession(accessToken: nil, refreshToken: nil, user: nil)
        applyGuestState()
        ObservabilityService.shared.setUserContext(userId: currentUserId, isGuest: isGuestMode)
        EntitlementManager.shared.resetCachedAccess()

        Task {
            await apiClient.setSessionTokens(accessToken: accessToken, refreshToken: refreshToken)
            await apiClient.logout()
            await apiClient.clearSessionTokens()
            await EntitlementManager.shared.refreshEntitlements()
        }
    }

    func signUp(email: String, password: String, displayName: String?) async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }
        ObservabilityService.shared.track(
            AnalyticsEvent.authAttempt,
            properties: ["method": "email", "mode": "signup"]
        )

        do {
            let response = try await apiClient.signUp(
                email: email,
                password: password,
                displayName: displayName
            )
            try await applyAuthenticatedState(response: response)
            ObservabilityService.shared.track(
                AnalyticsEvent.authSuccess,
                properties: ["method": "email", "mode": "signup"]
            )
        } catch {
            ObservabilityService.shared.track(
                AnalyticsEvent.authFailed,
                properties: ["method": "email", "mode": "signup"]
            )
            ObservabilityService.shared.capture(
                error: error,
                context: ["scope": "auth_signup"]
            )
            setError(error)
            throw error
        }
    }

    func login(email: String, password: String) async throws {
        isLoading = true
        authError = nil
        defer { isLoading = false }
        ObservabilityService.shared.track(
            AnalyticsEvent.authAttempt,
            properties: ["method": "email", "mode": "signin"]
        )

        do {
            let response = try await apiClient.login(email: email, password: password)
            try await applyAuthenticatedState(response: response)
            ObservabilityService.shared.track(
                AnalyticsEvent.authSuccess,
                properties: ["method": "email", "mode": "signin"]
            )
        } catch {
            ObservabilityService.shared.track(
                AnalyticsEvent.authFailed,
                properties: ["method": "email", "mode": "signin"]
            )
            ObservabilityService.shared.capture(
                error: error,
                context: ["scope": "auth_signin"]
            )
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
        ObservabilityService.shared.track(
            AnalyticsEvent.authAttempt,
            properties: ["method": "apple", "mode": "signin"]
        )

        do {
            let response = try await apiClient.signInWithApple(
                appleUserId: appleUserId,
                identityToken: identityToken,
                email: email,
                displayName: displayName
            )
            try await applyAuthenticatedState(response: response)
            ObservabilityService.shared.track(
                AnalyticsEvent.authSuccess,
                properties: ["method": "apple", "mode": "signin"]
            )
        } catch {
            ObservabilityService.shared.track(
                AnalyticsEvent.authFailed,
                properties: ["method": "apple", "mode": "signin"]
            )
            ObservabilityService.shared.capture(
                error: error,
                context: ["scope": "auth_apple_signin"]
            )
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

    func updateDisplayName(_ displayName: String) async throws {
        guard isAuthenticated, !isGuestMode else {
            let error = ProfileUpdateError.requiresAuthenticatedAccount
            setError(error)
            throw error
        }

        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            let error = ProfileUpdateError.invalidDisplayName
            setError(error)
            throw error
        }

        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let updatedUser = try await apiClient.updateProfile(displayName: trimmed)
            currentDisplayName = updatedUser.displayName
            defaults.set(updatedUser.displayName, forKey: userDisplayNameDefaultsKey)

            if let email = updatedUser.email {
                currentUserEmail = email
                defaults.set(email, forKey: userEmailDefaultsKey)
            }

            setManualCompEntitlement(
                isEnabled: updatedUser.manualComp ?? false,
                reason: updatedUser.manualCompReason,
                expiresAt: updatedUser.manualCompExpiresAt
            )
            authError = nil
            ObservabilityService.shared.track("profile_display_name_updated")
        } catch {
            setError(error)
            throw error
        }
    }

    func redeemInviteCode(_ code: String) async throws {
        guard isAuthenticated, !isGuestMode else {
            let error = InviteCodeError.requiresAuthenticatedAccount
            setError(error)
            throw error
        }

        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            let error = InviteCodeError.invalidCode
            setError(error)
            throw error
        }

        isLoading = true
        authError = nil
        defer { isLoading = false }

        do {
            let entitlements = try await apiClient.redeemInviteCode(code: trimmed)
            setManualCompEntitlement(
                isEnabled: entitlements.manualComp,
                reason: entitlements.manualCompReason,
                expiresAt: entitlements.manualCompExpiresAt
            )
            authError = nil
            ObservabilityService.shared.track("invite_code_redeemed")
            await EntitlementManager.shared.refreshEntitlements()
        } catch {
            setError(error)
            throw error
        }
    }

    func signOut() {
        clearError()
        ObservabilityService.shared.track(AnalyticsEvent.authSignOut)
        let accessToken = KeychainTokenStore.readToken()
        let refreshToken = KeychainTokenStore.readRefreshToken()

        persistSession(accessToken: nil, refreshToken: nil, user: nil)
        applyGuestState()
        ObservabilityService.shared.setUserContext(userId: currentUserId, isGuest: isGuestMode)
        EntitlementManager.shared.resetCachedAccess()

        Task {
            await apiClient.setSessionTokens(accessToken: accessToken, refreshToken: refreshToken)
            await apiClient.logout()
            await apiClient.clearSessionTokens()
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

        persistSession(accessToken: nil, refreshToken: nil, user: nil)
        applyGuestState()
        ObservabilityService.shared.track(AnalyticsEvent.authSignOut, properties: ["reason": "account_deleted"])
        ObservabilityService.shared.setUserContext(userId: currentUserId, isGuest: isGuestMode)
        EntitlementManager.shared.resetCachedAccess()
        await apiClient.clearSessionTokens()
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
        let accessToken = readSessionAccessToken()
        let refreshToken = KeychainTokenStore.readRefreshToken()
        let userId = defaults.string(forKey: userIdDefaultsKey)

        guard let refreshToken, let userId, !userId.isEmpty else {
            clearPersistedSession()
            applyGuestState()
            return
        }

        isAuthenticated = true
        isGuestMode = false
        currentUserId = userId
        currentUserEmail = defaults.string(forKey: userEmailDefaultsKey)
        currentDisplayName = defaults.string(forKey: userDisplayNameDefaultsKey)
        hasManualCompAccess = false
        manualCompReason = nil
        manualCompExpiresAt = nil
        defaults.removeObject(forKey: manualCompDefaultsKey)
        defaults.removeObject(forKey: manualCompReasonDefaultsKey)
        defaults.removeObject(forKey: manualCompExpiresAtDefaultsKey)

        Task {
            await apiClient.setSessionTokens(accessToken: accessToken, refreshToken: refreshToken)
            do {
                let refreshed = try await apiClient.refreshSession()
                try await applyAuthenticatedState(response: refreshed)
            } catch {
                ObservabilityService.shared.capture(
                    error: error,
                    level: .warning,
                    context: ["scope": "auth_restore_session"]
                )
                clearPersistedSession()
                applyGuestState()
                ObservabilityService.shared.setUserContext(userId: currentUserId, isGuest: isGuestMode)
                EntitlementManager.shared.resetCachedAccess()
                await apiClient.clearSessionTokens()
            }
        }
    }

    @discardableResult
    private func persistSession(
        accessToken: String?,
        refreshToken: String?,
        user: APIUser?
    ) -> Bool {
        if let accessToken, let refreshToken, let user {
            defaults.removeObject(forKey: tokenDefaultsKey)

            guard KeychainTokenStore.saveToken(accessToken) else {
                clearPersistedSession()
                return false
            }
            guard KeychainTokenStore.saveRefreshToken(refreshToken) else {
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

    private func readSessionAccessToken() -> String? {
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
        await apiClient.setSessionTokens(
            accessToken: response.accessToken,
            refreshToken: response.refreshToken
        )
        guard persistSession(
            accessToken: response.accessToken,
            refreshToken: response.refreshToken,
            user: response.user
        ) else {
            await apiClient.clearSessionTokens()
            applyGuestState()
            throw SessionPersistenceError.keychainSaveFailed
        }

        isAuthenticated = true
        isGuestMode = false
        currentUserId = response.user.id
        currentUserEmail = response.user.email
        currentDisplayName = response.user.displayName
        ObservabilityService.shared.setUserContext(userId: response.user.id, isGuest: false)
        setManualCompEntitlement(
            isEnabled: response.user.manualComp ?? false,
            reason: response.user.manualCompReason,
            expiresAt: response.user.manualCompExpiresAt
        )
        authError = nil
        await EntitlementManager.shared.refreshEntitlements()
    }

    private func clearPersistedSession() {
        KeychainTokenStore.clearSessionTokens()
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
        defaults.removeObject(forKey: manualCompDefaultsKey)
        defaults.removeObject(forKey: manualCompReasonDefaultsKey)
        defaults.removeObject(forKey: manualCompExpiresAtDefaultsKey)
    }

    private func setError(_ error: Error) {
        if let apiError = error as? APIClient.APIError {
            authError = apiError.errorDescription
        } else if let profileError = error as? ProfileUpdateError {
            authError = profileError.errorDescription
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

    enum ProfileUpdateError: LocalizedError {
        case requiresAuthenticatedAccount
        case invalidDisplayName

        var errorDescription: String? {
            switch self {
            case .requiresAuthenticatedAccount:
                return "Sign in to edit your profile."
            case .invalidDisplayName:
                return "Display name must be at least 2 characters."
            }
        }
    }

    enum InviteCodeError: LocalizedError {
        case requiresAuthenticatedAccount
        case invalidCode

        var errorDescription: String? {
            switch self {
            case .requiresAuthenticatedAccount:
                return "Sign in to redeem invite access."
            case .invalidCode:
                return "Enter your invite code."
            }
        }
    }
}
