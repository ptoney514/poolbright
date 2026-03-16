import Foundation
import SwiftData

enum ChemicalDoseUnit: String, CaseIterable, Identifiable {
    case oz
    case lb
    case flOz = "fl_oz"
    case gal
    case ml
    case l

    var id: String { rawValue }

    var label: String {
        switch self {
        case .oz: "oz"
        case .lb: "lb"
        case .flOz: "fl oz"
        case .gal: "gal"
        case .ml: "mL"
        case .l: "L"
        }
    }
}

@Model
final class ChemicalLog {
    var id: UUID
    var pool: Pool?
    var chemicalName: String
    var amount: Double
    var unitRaw: String
    var note: String
    var createdAt: Date
    var chemicalTypeRaw: String?
    var productName: String?
    var sourceReadingId: UUID?
    var resultNote: String?

    init(
        id: UUID = UUID(),
        pool: Pool? = nil,
        chemicalName: String,
        amount: Double,
        unit: ChemicalDoseUnit,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.pool = pool
        self.chemicalName = chemicalName
        self.amount = amount
        self.unitRaw = unit.rawValue
        self.note = note
        self.createdAt = createdAt
    }

    var unit: ChemicalDoseUnit {
        get { ChemicalDoseUnit(rawValue: unitRaw) ?? .oz }
        set { unitRaw = newValue.rawValue }
    }

    var chemicalType: ChemicalType? {
        get { chemicalTypeRaw.flatMap { ChemicalType(rawValue: $0) } }
        set { chemicalTypeRaw = newValue?.rawValue }
    }

    var amountFormatted: String {
        let value = amount.formatted(.number.precision(.fractionLength(0...2)))
        return "\(value) \(unit.label)"
    }
}
