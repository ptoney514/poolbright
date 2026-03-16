import Foundation
import SwiftData

@Model
final class Reading {
    var id: UUID
    var pool: Pool?
    var fc: Double?
    var ph: Double?
    var ta: Double?
    var cya: Double?
    var ch: Double?
    var salt: Double?
    var tempF: Double?
    var waterClarityRaw: String?
    var photoUrl: String?
    var dosageOutputJSON: String?
    var engineVersion: String
    var llmResponse: String?
    var llmModel: String?
    var llmPromptVersion: String?
    var userRating: Int?
    var userFeedback: String?
    var createdAt: Date
    var serverId: String?
    var cc: Double?
    var readinessScore: Int?
    var weatherSnapshotJSON: String?

    init(
        id: UUID = UUID(),
        pool: Pool? = nil,
        fc: Double? = nil,
        ph: Double? = nil,
        ta: Double? = nil,
        cya: Double? = nil,
        ch: Double? = nil,
        salt: Double? = nil,
        tempF: Double? = nil,
        waterClarity: WaterClarity? = nil,
        engineVersion: String = "1.0.0",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.pool = pool
        self.fc = fc
        self.ph = ph
        self.ta = ta
        self.cya = cya
        self.ch = ch
        self.salt = salt
        self.tempF = tempF
        self.waterClarityRaw = waterClarity?.rawValue
        self.engineVersion = engineVersion
        self.createdAt = createdAt
        self.serverId = nil
    }

    var waterClarity: WaterClarity? {
        get { waterClarityRaw.flatMap { WaterClarity(rawValue: $0) } }
        set { waterClarityRaw = newValue?.rawValue }
    }

    var dosageOutput: DosageOutput? {
        get {
            guard let json = dosageOutputJSON,
                  let data = json.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(DosageOutput.self, from: data)
        }
        set {
            guard let value = newValue,
                  let data = try? JSONEncoder().encode(value) else {
                dosageOutputJSON = nil
                return
            }
            dosageOutputJSON = String(data: data, encoding: .utf8)
        }
    }

    var weatherSnapshot: WeatherSnapshot? {
        get {
            guard let json = weatherSnapshotJSON,
                  let data = json.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(WeatherSnapshot.self, from: data)
        }
        set {
            guard let value = newValue,
                  let data = try? JSONEncoder().encode(value) else {
                weatherSnapshotJSON = nil
                return
            }
            weatherSnapshotJSON = String(data: data, encoding: .utf8)
        }
    }

    var dateFormatted: String {
        createdAt.formatted(date: .abbreviated, time: .shortened)
    }

    var dayFormatted: String {
        createdAt.formatted(date: .abbreviated, time: .omitted)
    }
}
