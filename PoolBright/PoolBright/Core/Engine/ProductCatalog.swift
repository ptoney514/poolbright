import Foundation

/// Static catalog of chemical products with dosing factors
struct ProductCatalog {

    /// All products for a given chemical type
    static func products(for type: ChemicalType) -> [ChemicalProduct] {
        switch type {
        case .fc: fcProducts
        case .cc: [] // CC doesn't have treatment products
        case .ph: phProducts
        case .alk: alkProducts
        case .cya: cyaProducts
        }
    }

    /// Default product for a chemical type
    static func defaultProduct(for type: ChemicalType) -> ChemicalProduct? {
        products(for: type).first
    }

    // MARK: - Free Chlorine Products

    static let fcProducts: [ChemicalProduct] = [
        ChemicalProduct(
            id: "liquid_chlorine",
            name: "Liquid Chlorine",
            chemicalType: .fc,
            direction: .raise,
            factor: DosageEngine.liquidChlorineOzPerPpmPer10kGal,
            unit: "fl oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "10% sodium hypochlorite"
        ),
        ChemicalProduct(
            id: "cal_hypo",
            name: "Cal-Hypo Shock",
            chemicalType: .fc,
            direction: .raise,
            factor: 1.5,
            unit: "oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "68% calcium hypochlorite"
        ),
        ChemicalProduct(
            id: "dichlor",
            name: "Dichlor Granules",
            chemicalType: .fc,
            direction: .raise,
            factor: 2.0,
            unit: "oz",
            alternateUnit: "tbsp",
            alternateUnitDivisor: 0.5,
            notes: "Also raises CYA"
        ),
    ]

    // MARK: - pH Products

    static let phProducts: [ChemicalProduct] = [
        ChemicalProduct(
            id: "soda_ash",
            name: "Soda Ash",
            chemicalType: .ph,
            direction: .raise,
            factor: 6.0,
            unit: "oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "Sodium carbonate — raises pH"
        ),
        ChemicalProduct(
            id: "borax",
            name: "Borax (20 Mule)",
            chemicalType: .ph,
            direction: .raise,
            factor: 17.0,
            unit: "oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "Also raises borates"
        ),
        ChemicalProduct(
            id: "muriatic_acid",
            name: "Muriatic Acid",
            chemicalType: .ph,
            direction: .lower,
            factor: DosageEngine.muriaticAcidOzPer01PhPer10kGal / 10.0,
            unit: "fl oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "31% HCl — lowers pH"
        ),
    ]

    // MARK: - Alkalinity Products

    static let alkProducts: [ChemicalProduct] = [
        ChemicalProduct(
            id: "baking_soda",
            name: "Baking Soda",
            chemicalType: .alk,
            direction: .raise,
            factor: DosageEngine.bakingSodaOzPer10TaPer10kGal / 10.0,
            unit: "oz",
            alternateUnit: "lbs",
            alternateUnitDivisor: 16.0,
            notes: "Raises alk with minimal pH change"
        ),
    ]

    // MARK: - CYA Products

    static let cyaProducts: [ChemicalProduct] = [
        ChemicalProduct(
            id: "cyanuric_acid",
            name: "Cyanuric Acid",
            chemicalType: .cya,
            direction: .raise,
            factor: DosageEngine.cyaOzPer10PpmPer10kGal / 10.0,
            unit: "oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "Dissolve in sock in skimmer"
        ),
        ChemicalProduct(
            id: "stabilizer_granules",
            name: "Stabilizer Granules",
            chemicalType: .cya,
            direction: .raise,
            factor: DosageEngine.cyaOzPer10PpmPer10kGal / 10.0,
            unit: "oz",
            alternateUnit: "cups",
            alternateUnitDivisor: 8.0,
            notes: "Same as CYA — different brand name"
        ),
    ]
}
