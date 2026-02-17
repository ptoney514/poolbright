import Foundation

enum SurfaceType: String, Codable, CaseIterable {
    case plaster
    case vinyl
    case fiberglass

    var label: String {
        switch self {
        case .plaster: "Plaster"
        case .vinyl: "Vinyl"
        case .fiberglass: "Fiberglass"
        }
    }

    var icon: String {
        switch self {
        case .plaster: "square.grid.3x3.fill"
        case .vinyl: "rectangle.fill"
        case .fiberglass: "capsule.fill"
        }
    }
}
