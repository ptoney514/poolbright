import Foundation
import SwiftData

@Model
final class Pool {
    var id: UUID
    var userId: String
    var name: String
    var volumeGallons: Int
    var poolType: String // "inground" or "aboveground"
    var surfaceType: String // SurfaceType rawValue
    var sanitizerType: String // SanitizerType rawValue
    var locationZip: String
    var locationCity: String
    var locationState: String
    var locationLat: Double?
    var locationLon: Double?
    var createdAt: Date
    var updatedAt: Date
    var serverId: String?

    @Relationship(deleteRule: .cascade, inverse: \Reading.pool)
    var readings: [Reading] = []

    @Relationship(deleteRule: .cascade, inverse: \ChemicalLog.pool)
    var chemicalLogs: [ChemicalLog] = []

    @Relationship(deleteRule: .cascade, inverse: \PoolNote.pool)
    var notes: [PoolNote] = []

    init(
        id: UUID = UUID(),
        userId: String = "guest",
        name: String,
        volumeGallons: Int,
        poolType: String = "inground",
        surfaceType: SurfaceType = .plaster,
        sanitizerType: SanitizerType = .chlorine,
        locationZip: String = "",
        locationCity: String = "",
        locationState: String = "",
        locationLat: Double? = nil,
        locationLon: Double? = nil
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.volumeGallons = volumeGallons
        self.poolType = poolType
        self.surfaceType = surfaceType.rawValue
        self.sanitizerType = sanitizerType.rawValue
        self.locationZip = locationZip
        self.locationCity = locationCity
        self.locationState = locationState
        self.locationLat = locationLat
        self.locationLon = locationLon
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var surface: SurfaceType {
        SurfaceType(rawValue: surfaceType) ?? .plaster
    }

    var sanitizer: SanitizerType {
        SanitizerType(rawValue: sanitizerType) ?? .chlorine
    }

    var volumeFormatted: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return "\(formatter.string(from: NSNumber(value: volumeGallons)) ?? "\(volumeGallons)") gal"
    }

    var latestReading: Reading? {
        readings.sorted { $0.createdAt > $1.createdAt }.first
    }
}
