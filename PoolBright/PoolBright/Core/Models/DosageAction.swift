import Foundation

struct DosageAction: Codable, Identifiable {
    var id = UUID()
    let chemical: Chemical
    let amountOz: Double
    let amountFriendly: String
    let reason: String
    let urgency: Urgency
    let safetyNote: String?

    enum Chemical: String, Codable, CaseIterable {
        case liquidChlorine = "liquid_chlorine"
        case muriaticAcid = "muriatic_acid"
        case bakingSoda = "baking_soda"
        case cya = "cya_stabilizer"
        case calciumChloride = "calcium_chloride"
        case borax = "borax"
        case sodaAsh = "soda_ash"

        var label: String {
            switch self {
            case .liquidChlorine: "Liquid Chlorine (10%)"
            case .muriaticAcid: "Muriatic Acid (31.45%)"
            case .bakingSoda: "Baking Soda"
            case .cya: "CYA / Stabilizer"
            case .calciumChloride: "Calcium Chloride"
            case .borax: "Borax (20 Mule Team)"
            case .sodaAsh: "Soda Ash"
            }
        }

        var icon: String {
            switch self {
            case .liquidChlorine: "drop.fill"
            case .muriaticAcid: "flask.fill"
            case .bakingSoda: "cube.fill"
            case .cya: "shield.fill"
            case .calciumChloride: "diamond.fill"
            case .borax: "sparkles"
            case .sodaAsh: "arrow.up.circle.fill"
            }
        }
    }

    enum Urgency: String, Codable {
        case now       // Do this immediately
        case soon      // Within 24 hours
        case routine   // Next maintenance window
        case monitor   // Watch but no action needed

        var label: String {
            switch self {
            case .now: "Do Now"
            case .soon: "Within 24h"
            case .routine: "Routine"
            case .monitor: "Monitor"
            }
        }
    }
}
