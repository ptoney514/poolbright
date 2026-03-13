import Foundation

actor APIClient {
    static let shared = APIClient()
    static let productionBaseURL = "https://poolbright-api.pernell.workers.dev"
    static let legacyBaseURL = "https://poolbright-api.workers.dev"

    let baseURL: String
    private var authToken: String?
    private var refreshToken: String?

    private var isRefreshingSession = false
    private var refreshWaiters: [CheckedContinuation<Bool, Never>] = []

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    static var defaultBaseURL: String {
        guard
            let configured = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
            !configured.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            return productionBaseURL
        }
        return configured
    }

    init(baseURL: String = APIClient.defaultBaseURL) {
        self.baseURL = baseURL
    }

    // MARK: - Session Management

    func setSessionTokens(accessToken: String?, refreshToken: String?) {
        self.authToken = accessToken
        self.refreshToken = refreshToken
    }

    func setAuthToken(_ token: String) {
        self.authToken = token
    }

    func setRefreshToken(_ token: String) {
        self.refreshToken = token
    }

    func clearAuthToken() {
        self.authToken = nil
    }

    func clearSessionTokens() {
        self.authToken = nil
        self.refreshToken = nil
    }

    // MARK: - Auth Endpoints

    func signUp(email: String, password: String, displayName: String?) async throws -> AuthResponse {
        let request = SignUpRequest(
            email: email,
            password: password,
            displayName: displayName
        )
        let response = try await post(
            "/auth/signup",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
        applySessionFromAuthResponse(response)
        return response
    }

    func login(email: String, password: String) async throws -> AuthResponse {
        let request = LoginRequest(email: email, password: password)
        let response = try await post(
            "/auth/login",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
        applySessionFromAuthResponse(response)
        return response
    }

    func signInWithApple(
        appleUserId: String,
        identityToken: String,
        email: String?,
        displayName: String?
    ) async throws -> AuthResponse {
        let request = AppleSignInRequest(
            appleUserId: appleUserId,
            identityToken: identityToken,
            email: email,
            displayName: displayName
        )
        let response = try await post(
            "/auth/apple",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
        applySessionFromAuthResponse(response)
        return response
    }

    @discardableResult
    func refreshSession() async throws -> AuthResponse {
        guard let refreshToken else {
            throw APIError.unauthorized
        }

        let response = try await performRefreshSession(refreshToken: refreshToken)
        applySessionFromAuthResponse(response)
        return response
    }

    func logout() async {
        do {
            var request = try makeRequest(path: "/auth/logout", method: "POST", includeAuthToken: true)
            request.httpBody = try encoder.encode(EmptyBody())
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            _ = try await URLSession.shared.data(for: request)
        } catch {
            // Best effort only. Local sign-out still clears credentials.
        }
        clearSessionTokens()
    }

    func requestPasswordReset(email: String) async throws -> AuthMessageResponse {
        let request = ForgotPasswordRequest(email: email)
        return try await post(
            "/auth/forgot-password",
            body: request,
            as: AuthMessageResponse.self,
            includeAuthToken: false
        )
    }

    func resetPassword(token: String, newPassword: String) async throws -> AuthResponse {
        let request = ResetPasswordRequest(token: token, newPassword: newPassword)
        let response = try await post(
            "/auth/reset-password",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
        applySessionFromAuthResponse(response)
        return response
    }

    func syncAppStoreReceipt(receiptData: String) async throws -> APIEntitlementsResponse {
        let request = ReceiptSyncRequest(receiptData: receiptData)
        return try await post(
            "/auth/receipt/ios",
            body: request,
            as: APIEntitlementsResponse.self,
            includeAuthToken: true
        )
    }

    func fetchEntitlements() async throws -> APIEntitlementsResponse {
        try await get("/auth/entitlements", as: APIEntitlementsResponse.self)
    }

    func redeemInviteCode(code: String) async throws -> APIEntitlementsResponse {
        let request = RedeemCodeRequest(code: code)
        return try await post(
            "/auth/redeem-code",
            body: request,
            as: APIEntitlementsResponse.self,
            includeAuthToken: true
        )
    }

    func updateProfile(displayName: String) async throws -> APIUser {
        let request = UpdateProfileRequest(displayName: displayName)
        return try await patch(
            "/auth/profile",
            body: request,
            as: UserResponse.self,
            includeAuthToken: true
        ).user
    }

    func deleteAccount() async throws {
        try await delete("/auth/account")
        clearSessionTokens()
    }

    // MARK: - Pool Endpoints

    func fetchPools() async throws -> [APIPool] {
        try await get("/pools", as: PoolsResponse.self).pools
    }

    func createPool(_ pool: CreatePoolRequest) async throws -> APIPool {
        try await post("/pools", body: pool, as: PoolResponse.self).pool
    }

    func updatePool(poolId: String, pool: UpdatePoolRequest) async throws -> APIPool {
        try await put("/pools/\(poolId)", body: pool, as: PoolResponse.self).pool
    }

    func deletePool(poolId: String) async throws {
        try await delete("/pools/\(poolId)")
    }

    // MARK: - Reading Endpoints

    func fetchReadings(poolId: String, page: Int = 1, limit: Int = 20) async throws -> PaginatedReadings {
        try await get("/pools/\(poolId)/readings?page=\(page)&limit=\(limit)", as: PaginatedReadings.self)
    }

    func createReading(poolId: String, reading: CreateReadingRequest) async throws -> APIReading {
        try await post("/pools/\(poolId)/readings", body: reading, as: ReadingResponse.self).reading
    }

    func updateReading(readingId: String, update: UpdateReadingRequest) async throws -> APIReading {
        try await put("/readings/\(readingId)", body: update, as: ReadingResponse.self).reading
    }

    // MARK: - Generic HTTP Methods

    private func get<T: Decodable>(
        _ path: String,
        as type: T.Type,
        includeAuthToken: Bool = true
    ) async throws -> T {
        let request = try makeRequest(path: path, method: "GET", includeAuthToken: includeAuthToken)
        return try await execute(request, as: type)
    }

    private func post<B: Encodable, T: Decodable>(
        _ path: String,
        body: B,
        as type: T.Type,
        includeAuthToken: Bool = true
    ) async throws -> T {
        var request = try makeRequest(path: path, method: "POST", includeAuthToken: includeAuthToken)
        request.httpBody = try encoder.encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await execute(request, as: type)
    }

    private func put<B: Encodable, T: Decodable>(
        _ path: String,
        body: B,
        as type: T.Type,
        includeAuthToken: Bool = true
    ) async throws -> T {
        var request = try makeRequest(path: path, method: "PUT", includeAuthToken: includeAuthToken)
        request.httpBody = try encoder.encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await execute(request, as: type)
    }

    private func patch<B: Encodable, T: Decodable>(
        _ path: String,
        body: B,
        as type: T.Type,
        includeAuthToken: Bool = true
    ) async throws -> T {
        var request = try makeRequest(path: path, method: "PATCH", includeAuthToken: includeAuthToken)
        request.httpBody = try encoder.encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await execute(request, as: type)
    }

    private func delete(
        _ path: String,
        includeAuthToken: Bool = true,
        allowTokenRefresh: Bool = true
    ) async throws {
        let request = try makeRequest(path: path, method: "DELETE", includeAuthToken: includeAuthToken)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                context: failureContext(for: request, scope: "api_delete_network")
            )
            throw APIError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            let invalidResponseError = APIError.networkError("Invalid response")
            ObservabilityService.shared.capture(
                message: "Invalid HTTP response object.",
                context: failureContext(for: request, scope: "api_delete_invalid_response")
            )
            throw invalidResponseError
        }

        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401,
               allowTokenRefresh,
               request.value(forHTTPHeaderField: "Authorization") != nil,
               await tryRefreshSession() {
                return try await delete(path, includeAuthToken: includeAuthToken, allowTokenRefresh: false)
            }

            if http.statusCode == 401 {
                clearSessionTokens()
                await MainActor.run {
                    AuthManager.shared.signOut()
                }
                throw APIError.unauthorized
            }

            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            let errorMessage = errorBody?.error ?? "Unknown error"
            let serverError = APIError.serverError(http.statusCode, errorMessage)
            captureServerFailureIfNeeded(serverError, request: request, statusCode: http.statusCode)
            throw serverError
        }
    }

    private func makeRequest(
        path: String,
        method: String,
        includeAuthToken: Bool = true
    ) throws -> URLRequest {
        guard let url = URL(string: baseURL + path) else {
            throw APIError.invalidURL(path)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if includeAuthToken, let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func execute<T: Decodable>(
        _ request: URLRequest,
        as type: T.Type,
        allowTokenRefresh: Bool = true
    ) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                context: failureContext(for: request, scope: "api_execute_network")
            )
            throw APIError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            let invalidResponseError = APIError.networkError("Invalid response")
            ObservabilityService.shared.capture(
                message: "Invalid HTTP response object.",
                context: failureContext(for: request, scope: "api_execute_invalid_response")
            )
            throw invalidResponseError
        }

        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401,
               allowTokenRefresh,
               request.value(forHTTPHeaderField: "Authorization") != nil,
               await tryRefreshSession() {
                var retriedRequest = request
                if let authToken {
                    retriedRequest.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
                }
                return try await execute(retriedRequest, as: type, allowTokenRefresh: false)
            }

            if http.statusCode == 401 {
                clearSessionTokens()
                await MainActor.run {
                    AuthManager.shared.signOut()
                }
                throw APIError.unauthorized
            }

            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            let errorMessage = errorBody?.error ?? "Unknown error"
            let serverError = APIError.serverError(http.statusCode, errorMessage)
            captureServerFailureIfNeeded(serverError, request: request, statusCode: http.statusCode)
            throw serverError
        }

        do {
            return try decoder.decode(type, from: data)
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                context: failureContext(for: request, scope: "api_decode_failure")
            )
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    private func tryRefreshSession() async -> Bool {
        if isRefreshingSession {
            return await withCheckedContinuation { continuation in
                refreshWaiters.append(continuation)
            }
        }

        isRefreshingSession = true
        defer {
            isRefreshingSession = false
        }

        let success: Bool
        if let refreshToken {
            do {
                let response = try await performRefreshSession(refreshToken: refreshToken)
                applySessionFromAuthResponse(response)
                success = true
            } catch {
                success = false
            }
        } else {
            success = false
        }

        let waiters = refreshWaiters
        refreshWaiters.removeAll(keepingCapacity: false)
        for waiter in waiters {
            waiter.resume(returning: success)
        }

        return success
    }

    private func performRefreshSession(refreshToken: String) async throws -> AuthResponse {
        let refreshRequest = RefreshTokenRequest(refreshToken: refreshToken)
        var request = try makeRequest(path: "/auth/refresh", method: "POST", includeAuthToken: false)
        request.httpBody = try encoder.encode(refreshRequest)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                level: .warning,
                context: failureContext(for: request, scope: "api_refresh_network")
            )
            throw APIError.networkError(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            ObservabilityService.shared.capture(
                message: "Invalid HTTP response object during refresh session.",
                level: .warning,
                context: failureContext(for: request, scope: "api_refresh_invalid_response")
            )
            throw APIError.networkError("Invalid response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            let errorMessage = errorBody?.error ?? "Session refresh failed"
            let serverError = APIError.serverError(http.statusCode, errorMessage)
            captureServerFailureIfNeeded(serverError, request: request, statusCode: http.statusCode)
            throw serverError
        }

        do {
            return try decoder.decode(AuthResponse.self, from: data)
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                level: .warning,
                context: failureContext(for: request, scope: "api_refresh_decode_failure")
            )
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    private func applySessionFromAuthResponse(_ response: AuthResponse) {
        authToken = response.accessToken
        refreshToken = response.refreshToken
        _ = KeychainTokenStore.saveToken(response.accessToken)
        _ = KeychainTokenStore.saveRefreshToken(response.refreshToken)
    }

    private func captureServerFailureIfNeeded(
        _ error: APIError,
        request: URLRequest,
        statusCode: Int
    ) {
        guard statusCode >= 500 else { return }
        ObservabilityService.shared.capture(
            message: error.errorDescription ?? "API server failure",
            context: failureContext(for: request, scope: "api_server_error", statusCode: statusCode)
        )
    }

    private func failureContext(
        for request: URLRequest,
        scope: String,
        statusCode: Int? = nil
    ) -> [String: String] {
        var context: [String: String] = [
            "scope": scope,
            "method": request.httpMethod ?? "UNKNOWN",
            "path": request.url?.path ?? "unknown"
        ]
        if let host = request.url?.host {
            context["host"] = host
        }
        if let statusCode {
            context["status_code"] = String(statusCode)
        }
        return context
    }

    // MARK: - Error Types

    enum APIError: LocalizedError {
        case invalidURL(String)
        case networkError(String)
        case serverError(Int, String)
        case decodingError(String)
        case unauthorized

        var errorDescription: String? {
            switch self {
            case .invalidURL(let path): "Invalid URL: \(path)"
            case .networkError(let msg): msg
            case .serverError(let code, let msg): "Server error \(code): \(msg)"
            case .decodingError(let msg): "Decoding error: \(msg)"
            case .unauthorized: "Not authorized"
            }
        }
    }
}

// MARK: - API DTOs

struct APIPool: Codable {
    let id: String
    let userId: String
    let name: String
    let volumeGallons: Int
    let poolType: String
    let surfaceType: String
    let sanitizerType: String
    let locationZip: String?
    let locationCity: String?
    let locationState: String?
    let locationLat: Double?
    let locationLon: Double?
    let createdAt: Date?
    let updatedAt: Date?
}

struct APIUser: Codable {
    let id: String
    let email: String?
    let displayName: String?
    let manualComp: Bool?
    let manualCompReason: String?
    let manualCompExpiresAt: Date?
    let appStoreActive: Bool?
    let appStoreProductId: String?
    let appStoreExpiresAt: Date?
    let appStoreEnvironment: String?
    let hasProAccess: Bool?
    let accessTier: String?
}

struct APIReading: Codable {
    let id: String
    let poolId: String
    let fc: Double?
    let ph: Double?
    let ta: Double?
    let cya: Double?
    let ch: Double?
    let tempF: Double?
    let waterClarity: String?
    let dosageOutput: [String: AnyCodable]?
    let userRating: Int?
    let userFeedback: String?
    let createdAt: Date?
    let updatedAt: Date?
}

struct CreatePoolRequest: Codable {
    let name: String
    let volumeGallons: Int
    let poolType: String
    let surfaceType: String
    let sanitizerType: String
    let locationZip: String?
    let locationCity: String?
    let locationState: String?
    let locationLat: Double?
    let locationLon: Double?
}

struct UpdatePoolRequest: Codable {
    let name: String
    let volumeGallons: Int
    let poolType: String
    let surfaceType: String
    let sanitizerType: String
    let locationZip: String?
    let locationCity: String?
    let locationState: String?
    let locationLat: Double?
    let locationLon: Double?
}

struct CreateReadingRequest: Codable {
    let fc: Double?
    let ph: Double?
    let ta: Double?
    let cya: Double?
    let ch: Double?
    let tempF: Double?
    let waterClarity: String?
    let dosageOutput: [String: AnyCodable]?
    let userRating: Int?
    let userFeedback: String?
}

struct UpdateReadingRequest: Codable {
    let userRating: Int?
    let userFeedback: String?
}

struct AppleSignInRequest: Encodable {
    let appleUserId: String
    let identityToken: String
    let email: String?
    let displayName: String?
}

struct SignUpRequest: Encodable {
    let email: String
    let password: String
    let displayName: String?
}

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

struct ForgotPasswordRequest: Encodable {
    let email: String
}

struct ResetPasswordRequest: Encodable {
    let token: String
    let newPassword: String
}

struct RefreshTokenRequest: Encodable {
    let refreshToken: String
}

struct ReceiptSyncRequest: Encodable {
    let receiptData: String
}

struct RedeemCodeRequest: Encodable {
    let code: String
}

struct UpdateProfileRequest: Encodable {
    let displayName: String
}

struct EmptyBody: Encodable {}

struct SuccessResponse: Decodable {
    let success: Bool
}

struct PoolsResponse: Decodable {
    let pools: [APIPool]
}

struct PoolResponse: Decodable {
    let pool: APIPool
}

struct ReadingResponse: Decodable {
    let reading: APIReading
}

struct UserResponse: Decodable {
    let user: APIUser
}

struct PaginatedReadings: Decodable {
    let readings: [APIReading]
    let pagination: Pagination

    struct Pagination: Decodable {
        let page: Int
        let limit: Int
        let total: Int
        let totalPages: Int
    }
}

struct AuthResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let user: APIUser

    var token: String {
        accessToken
    }

    private enum CodingKeys: String, CodingKey {
        case accessToken
        case refreshToken
        case token
        case user
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try container.decodeIfPresent(String.self, forKey: .accessToken)
            ?? container.decode(String.self, forKey: .token)
        refreshToken = try container.decode(String.self, forKey: .refreshToken)
        user = try container.decode(APIUser.self, forKey: .user)
    }
}

struct APIEntitlementsResponse: Decodable {
    let manualComp: Bool
    let manualCompReason: String?
    let manualCompExpiresAt: Date?
    let appStoreActive: Bool
    let appStoreProductId: String?
    let appStoreExpiresAt: Date?
    let appStoreEnvironment: String?
    let hasProAccess: Bool
    let accessTier: String

    private enum CodingKeys: String, CodingKey {
        case manualComp
        case manualCompReason
        case manualCompExpiresAt
        case appStoreActive
        case appStoreProductId
        case appStoreExpiresAt
        case appStoreEnvironment
        case hasProAccess
        case accessTier
        case entitlements
    }

    private struct NestedEntitlements: Decodable {
        let manualComp: Bool?
        let manualCompReason: String?
        let manualCompExpiresAt: Date?
        let appStoreActive: Bool?
        let appStoreProductId: String?
        let appStoreExpiresAt: Date?
        let appStoreEnvironment: String?
        let hasProAccess: Bool?
        let accessTier: String?
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let nested = try container.decodeIfPresent(NestedEntitlements.self, forKey: .entitlements)

        manualComp = try container.decodeIfPresent(Bool.self, forKey: .manualComp)
            ?? nested?.manualComp
            ?? false
        manualCompReason = try container.decodeIfPresent(String.self, forKey: .manualCompReason)
            ?? nested?.manualCompReason
        manualCompExpiresAt = try container.decodeIfPresent(Date.self, forKey: .manualCompExpiresAt)
            ?? nested?.manualCompExpiresAt

        appStoreActive = try container.decodeIfPresent(Bool.self, forKey: .appStoreActive)
            ?? nested?.appStoreActive
            ?? false
        appStoreProductId = try container.decodeIfPresent(String.self, forKey: .appStoreProductId)
            ?? nested?.appStoreProductId
        appStoreExpiresAt = try container.decodeIfPresent(Date.self, forKey: .appStoreExpiresAt)
            ?? nested?.appStoreExpiresAt
        appStoreEnvironment = try container.decodeIfPresent(String.self, forKey: .appStoreEnvironment)
            ?? nested?.appStoreEnvironment

        hasProAccess = try container.decodeIfPresent(Bool.self, forKey: .hasProAccess)
            ?? nested?.hasProAccess
            ?? manualComp
        accessTier = try container.decodeIfPresent(String.self, forKey: .accessTier)
            ?? nested?.accessTier
            ?? (hasProAccess ? "pro" : "free")
    }
}

struct AuthMessageResponse: Decodable {
    let message: String
}

struct ErrorResponse: Decodable {
    let error: String
    let details: String?
}

// MARK: - AnyCodable for flexible JSON

struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let int = try? container.decode(Int.self) { value = int }
        else if let double = try? container.decode(Double.self) { value = double }
        else if let string = try? container.decode(String.self) { value = string }
        else if let bool = try? container.decode(Bool.self) { value = bool }
        else { value = "" }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let int = value as? Int { try container.encode(int) }
        else if let double = value as? Double { try container.encode(double) }
        else if let string = value as? String { try container.encode(string) }
        else if let bool = value as? Bool { try container.encode(bool) }
    }
}
