import Foundation

enum SanitizerType: String, Codable, CaseIterable {
    case chlorine
    case salt
    case bromine

    var label: String {
        switch self {
        case .chlorine: "Chlorine"
        case .salt: "Salt Water"
        case .bromine: "Bromine"
        }
    }

    var icon: String {
        switch self {
        case .chlorine: "drop.fill"
        case .salt: "water.waves"
        case .bromine: "atom"
        }
    }

    var description: String {
        switch self {
        case .chlorine: "Traditional chlorine — most common"
        case .salt: "Salt water generator — converts salt to chlorine"
        case .bromine: "Bromine — common for spas and hot tubs"
        }
    }
}
