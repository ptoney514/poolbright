import Foundation

/// Holds the in-progress text inputs for the V7 chemical grid
@Observable
@MainActor
final class ActiveTestingSession {
    var fcText = ""
    var ccText = ""
    var phText = ""
    var alkText = ""
    var cyaText = ""

    /// Parse current text inputs into typed readings
    var parsedReadings: [ChemicalType: Double] {
        var readings: [ChemicalType: Double] = [:]
        if let v = InputParser.parse(fcText) { readings[.fc] = v }
        if let v = InputParser.parse(ccText) { readings[.cc] = v }
        if let v = InputParser.parse(phText) { readings[.ph] = v }
        if let v = InputParser.parse(alkText) { readings[.alk] = v }
        if let v = InputParser.parse(cyaText) { readings[.cya] = v }
        return readings
    }

    var enteredCount: Int {
        ChemicalType.gridChemicals.filter { type in
            switch type {
            case .fc: !fcText.isEmpty && InputParser.parse(fcText) != nil
            case .ph: !phText.isEmpty && InputParser.parse(phText) != nil
            case .alk: !alkText.isEmpty && InputParser.parse(alkText) != nil
            case .cya: !cyaText.isEmpty && InputParser.parse(cyaText) != nil
            case .cc: false
            }
        }.count
    }

    func clear() {
        fcText = ""
        ccText = ""
        phText = ""
        alkText = ""
        cyaText = ""
    }
}
