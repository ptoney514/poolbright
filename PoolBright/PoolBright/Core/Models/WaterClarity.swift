import Foundation

enum WaterClarity: String, Codable, CaseIterable {
    case clear
    case hazy
    case cloudy
    case green

    var label: String {
        switch self {
        case .clear: "Clear"
        case .hazy: "Hazy"
        case .cloudy: "Cloudy"
        case .green: "Green"
        }
    }

    var emoji: String {
        switch self {
        case .clear: "💎"
        case .hazy: "🌫️"
        case .cloudy: "☁️"
        case .green: "🟢"
        }
    }
}
