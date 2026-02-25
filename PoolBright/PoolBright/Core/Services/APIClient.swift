import Foundation

actor APIClient {
    static let shared = APIClient()

    let baseURL: String
    private var authToken: String?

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

    init(baseURL: String = "https://poolbright-api.workers.dev") {
        self.baseURL = baseURL
    }

    // MARK: - Token Management

    func setAuthToken(_ token: String) {
        self.authToken = token
    }

    func clearAuthToken() {
        self.authToken = nil
    }

    // MARK: - Auth Endpoints

    func signUp(email: String, password: String, displayName: String?) async throws -> AuthResponse {
        let request = SignUpRequest(
            email: email,
            password: password,
            displayName: displayName
        )
        return try await post(
            "/auth/signup",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
    }

    func login(email: String, password: String) async throws -> AuthResponse {
        let request = LoginRequest(email: email, password: password)
        return try await post(
            "/auth/login",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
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
        return try await post(
            "/auth/apple",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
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
        return try await post(
            "/auth/reset-password",
            body: request,
            as: AuthResponse.self,
            includeAuthToken: false
        )
    }

    func fetchEntitlements() async throws -> APIEntitlementsResponse {
        try await get("/auth/entitlements", as: APIEntitlementsResponse.self)
    }

    func deleteAccount() async throws {
        try await delete("/auth/account")
    }

    // MARK: - Pool Endpoints

    func fetchPools() async throws -> [APIPool] {
        try await get("/pools", as: PoolsResponse.self).pools
    }

    func createPool(_ pool: CreatePoolRequest) async throws -> APIPool {
        try await post("/pools", body: pool, as: PoolResponse.self).pool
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

    private func delete(_ path: String, includeAuthToken: Bool = true) async throws {
        let request = try makeRequest(path: path, method: "DELETE", includeAuthToken: includeAuthToken)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.networkError("Invalid response")
        }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401 {
                self.authToken = nil
                await MainActor.run { AuthManager.shared.signOut() }
                throw APIError.unauthorized
            }
            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw APIError.serverError(http.statusCode, errorBody?.error ?? "Unknown error")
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

    private func execute<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw APIError.networkError("Invalid response")
        }

        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401 {
                self.authToken = nil
                await MainActor.run {
                    AuthManager.shared.signOut()
                }
                throw APIError.unauthorized
            }
            let errorBody = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            throw APIError.serverError(http.statusCode, errorBody?.error ?? "Unknown error")
        }

        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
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

struct CreatePoolRequest: Encodable {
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

struct PoolsResponse: Decodable {
    let pools: [APIPool]
}

struct PoolResponse: Decodable {
    let pool: APIPool
}

struct ReadingResponse: Decodable {
    let reading: APIReading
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
    let token: String
    let user: APIUser
}

struct APIEntitlementsResponse: Decodable {
    let manualComp: Bool
    let manualCompReason: String?
    let manualCompExpiresAt: Date?

    private enum CodingKeys: String, CodingKey {
        case manualComp
        case manualCompReason
        case manualCompExpiresAt
        case entitlements
    }

    private struct NestedEntitlements: Decodable {
        let manualComp: Bool?
        let manualCompReason: String?
        let manualCompExpiresAt: Date?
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
