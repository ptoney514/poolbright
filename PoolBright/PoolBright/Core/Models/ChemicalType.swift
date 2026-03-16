import Foundation

/// V7 chemical types for the testing co-pilot grid
enum ChemicalType: String, CaseIterable, Codable, Hashable, Identifiable {
    case fc, cc, ph, alk, cya

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fc: "Free Chlorine"
        case .cc: "Combined Chlorine"
        case .ph: "pH"
        case .alk: "Alkalinity"
        case .cya: "CYA / Stabilizer"
        }
    }

    var shortLabel: String {
        switch self {
        case .fc: "FC"
        case .cc: "CC"
        case .ph: "pH"
        case .alk: "TA"
        case .cya: "CYA"
        }
    }

    var unit: String {
        switch self {
        case .fc, .cc, .alk, .cya: "ppm"
        case .ph: ""
        }
    }

    /// Default ideal range for display when CYA-adjusted targets aren't available
    var defaultIdealRange: ClosedRange<Double> {
        switch self {
        case .fc: 2.0...4.0
        case .cc: 0.0...0.5
        case .ph: 7.2...7.6
        case .alk: 80.0...120.0
        case .cya: 30.0...50.0
        }
    }

    /// Primary chemicals shown in the 2x2 home grid
    static var gridChemicals: [ChemicalType] {
        [.fc, .ph, .alk, .cya]
    }
}

enum AdjustDirection: String, Codable, Hashable {
    case raise, lower
}
