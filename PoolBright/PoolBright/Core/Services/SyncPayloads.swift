import Foundation

struct CreatePoolSyncPayload: Codable {
    let localPoolId: UUID
    let request: CreatePoolRequest
}

struct UpdatePoolSyncPayload: Codable {
    let serverPoolId: String
    let request: UpdatePoolRequest
}

struct DeletePoolSyncPayload: Codable {
    let serverPoolId: String
}

struct CreateReadingSyncPayload: Codable {
    let localReadingId: UUID
    let serverPoolId: String
    let request: CreateReadingRequest
}

struct UpdateReadingSyncPayload: Codable {
    let serverReadingId: String
    let request: UpdateReadingRequest
}
