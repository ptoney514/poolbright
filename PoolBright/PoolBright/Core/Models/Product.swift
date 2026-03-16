import Foundation

/// A chemical product used for pool treatment with dosing factor
/// Named `ChemicalProduct` to avoid collision with StoreKit's `Product`
struct ChemicalProduct: Identifiable, Hashable {
    let id: String
    let name: String
    let chemicalType: ChemicalType
    let direction: AdjustDirection
    /// Dosing factor: oz (or lb) of product per 1 unit of chemical change per 10,000 gallons
    let factor: Double
    let unit: String
    let alternateUnit: String?
    let alternateUnitDivisor: Double?
    let notes: String?

    init(
        id: String,
        name: String,
        chemicalType: ChemicalType,
        direction: AdjustDirection,
        factor: Double,
        unit: String,
        alternateUnit: String? = nil,
        alternateUnitDivisor: Double? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.name = name
        self.chemicalType = chemicalType
        self.direction = direction
        self.factor = factor
        self.unit = unit
        self.alternateUnit = alternateUnit
        self.alternateUnitDivisor = alternateUnitDivisor
        self.notes = notes
    }
}
