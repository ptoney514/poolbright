import Foundation

/// Severity level of a chemical evaluation
enum EvaluationLevel: String, Hashable {
    case ok
    case warn
    case crit
}

/// Tags describing contextual factors in an evaluation
enum FeedbackTag: String, Hashable, CaseIterable, Identifiable {
    case uv = "UV"
    case temp = "Temp"
    case rain = "Rain"
    case wind = "Wind"
    case crossRef = "Cross-ref"
    case stable = "Stable"
    case action = "Action"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .uv: "sun.max.fill"
        case .temp: "thermometer.medium"
        case .rain: "cloud.rain.fill"
        case .wind: "wind"
        case .crossRef: "arrow.triangle.branch"
        case .stable: "checkmark.seal.fill"
        case .action: "wrench.adjustable.fill"
        }
    }
}

/// Result of evaluating a single chemical reading
struct EvaluationResult: Hashable {
    let chemicalType: ChemicalType
    let level: EvaluationLevel
    let scoreContribution: Int
    let maxScore: Int
    let feedback: String
    let tags: [FeedbackTag]
    let dosingAdvice: String?

    var isActionNeeded: Bool {
        level != .ok
    }

    var statusText: String {
        switch level {
        case .ok: "In range"
        case .warn: "Attention"
        case .crit: "Critical"
        }
    }

    var statusIcon: String {
        switch level {
        case .ok: "checkmark.circle.fill"
        case .warn: "exclamationmark.triangle.fill"
        case .crit: "xmark.circle.fill"
        }
    }
}

/// Context provided to the evaluation engine
struct EvaluationContext: Hashable {
    let readings: [ChemicalType: Double]
    let weather: WeatherSnapshot?
    let poolGallons: Int

    init(
        readings: [ChemicalType: Double] = [:],
        weather: WeatherSnapshot? = nil,
        poolGallons: Int = 15000
    ) {
        self.readings = readings
        self.weather = weather
        self.poolGallons = poolGallons
    }
}

/// Result from the suggestion engine
struct SuggestionResult: Hashable {
    let suggestedChemical: ChemicalType
    let reason: String
    let explanation: String
}
