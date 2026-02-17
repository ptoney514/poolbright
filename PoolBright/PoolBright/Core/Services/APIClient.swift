import Foundation

actor APIClient {
    let baseURL: String

    init(baseURL: String = "https://api.poolbright.app") {
        self.baseURL = baseURL
    }

    // TODO: Phase 2 — implement real API calls to Hono on Cloudflare Workers

    func fetch<T: Decodable>(_ path: String, as type: T.Type) async throws -> T {
        // Placeholder: Phase 2 will make real network requests
        throw APIError.notImplemented
    }

    func post<T: Encodable, R: Decodable>(_ path: String, body: T, as responseType: R.Type) async throws -> R {
        // Placeholder: Phase 2 will make real network requests
        throw APIError.notImplemented
    }

    enum APIError: LocalizedError {
        case notImplemented
        case networkError(String)
        case decodingError

        var errorDescription: String? {
            switch self {
            case .notImplemented: "API not yet implemented"
            case .networkError(let msg): msg
            case .decodingError: "Failed to decode response"
            }
        }
    }
}
