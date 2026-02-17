import Foundation

/// Pure computation engine that calculates chemical dosage recommendations
/// based on TFP Pool School CYA-adjusted FC targets.
struct DosageEngine {

    // MARK: - CYA-Adjusted FC Targets (TFP Pool School)
    // Each entry: CYA level -> (minimum FC, target FC, SLAM FC)

    struct FCTarget {
        let min: Double
        let target: Double
        let slam: Double
    }

    static let cyaTargets: [(cya: Int, target: FCTarget)] = [
        (0,  FCTarget(min: 1, target: 3, slam: 10)),
        (20, FCTarget(min: 2, target: 3, slam: 10)),
        (30, FCTarget(min: 2, target: 4, slam: 12)),
        (40, FCTarget(min: 3, target: 5, slam: 16)),
        (50, FCTarget(min: 4, target: 6, slam: 20)),
        (60, FCTarget(min: 5, target: 7, slam: 24)),
        (70, FCTarget(min: 6, target: 8, slam: 28)),
        (80, FCTarget(min: 7, target: 9, slam: 31)),
    ]

    // MARK: - Chemical Dosage Constants

    /// Liquid chlorine (10% sodium hypochlorite): 1.28 fl oz raises FC by 1 ppm per 10,000 gallons
    static let liquidChlorineOzPerPpmPer10kGal: Double = 1.28

    /// Muriatic acid (31.45%): ~25.6 fl oz lowers pH by 0.1 in 10,000 gallons (approximate)
    static let muriaticAcidOzPer01PhPer10kGal: Double = 25.6

    /// Baking soda: ~1.5 lbs (24 oz by weight) raises TA by 10 ppm in 10,000 gallons
    static let bakingSodaOzPer10TaPer10kGal: Double = 24.0

    /// CYA stabilizer: ~13 oz (weight) raises CYA by 10 ppm in 10,000 gallons
    static let cyaOzPer10PpmPer10kGal: Double = 13.0

    // MARK: - Public API

    static func calculate(pool: Pool, reading: Reading) -> DosageOutput {
        var actions: [DosageAction] = []
        var whatIsGood: [String] = []
        let volumeFactor = Double(pool.volumeGallons) / 10_000.0

        let cya = reading.cya ?? 0
        let fcTarget = interpolatedFCTarget(forCYA: cya)

        // --- Free Chlorine ---
        if let fc = reading.fc {
            if fc < fcTarget.min {
                let deficit = fcTarget.target - fc
                let oz = deficit * liquidChlorineOzPerPpmPer10kGal * volumeFactor
                let urgency: DosageAction.Urgency = fc == 0 ? .now : .soon
                actions.append(DosageAction(
                    chemical: .liquidChlorine,
                    amountOz: oz,
                    amountFriendly: oz.friendlyVolume,
                    reason: fc == 0
                        ? "FC is 0 -- add chlorine immediately to prevent algae"
                        : "FC is below minimum (\(fcTarget.min.chemValue) ppm for your CYA level). Target: \(fcTarget.target.chemValue) ppm",
                    urgency: urgency,
                    safetyNote: "Add chlorine in the evening. Keep pump running."
                ))
            } else {
                whatIsGood.append("FC is in range (\(fc.chemValue) ppm)")
            }
        }

        // --- pH ---
        if let ph = reading.ph {
            if ph > 7.8 {
                let stepsOver = (ph - 7.5) / 0.1
                let oz = stepsOver * muriaticAcidOzPer01PhPer10kGal * volumeFactor
                let urgency: DosageAction.Urgency = ph > 8.0 ? .now : .soon
                actions.append(DosageAction(
                    chemical: .muriaticAcid,
                    amountOz: oz,
                    amountFriendly: oz.friendlyVolume,
                    reason: "pH is high (\(ph.chemValue)). Target: 7.5",
                    urgency: urgency,
                    safetyNote: "Add acid with pump running. Avoid splashing. Wait 30 min before retesting."
                ))
            } else if ph < 7.2 {
                let stepsUnder = (7.5 - ph) / 0.1
                let oz = stepsUnder * 6.0 * volumeFactor // borax: ~6 oz per 0.1 pH per 10k gal
                actions.append(DosageAction(
                    chemical: .borax,
                    amountOz: oz,
                    amountFriendly: oz.friendlyWeight,
                    reason: "pH is low (\(ph.chemValue)). Target: 7.5",
                    urgency: ph < 7.0 ? .now : .soon,
                    safetyNote: nil
                ))
            } else {
                whatIsGood.append("pH is in range (\(ph.chemValue))")
            }
        }

        // --- Total Alkalinity ---
        if let ta = reading.ta {
            if ta < 80 {
                let deficit = 80.0 - ta
                let stepsOf10 = deficit / 10.0
                let oz = stepsOf10 * bakingSodaOzPer10TaPer10kGal * volumeFactor
                actions.append(DosageAction(
                    chemical: .bakingSoda,
                    amountOz: oz,
                    amountFriendly: oz.friendlyWeight,
                    reason: "TA is low (\(ta.chemValue) ppm). Target: 80-120 ppm",
                    urgency: .routine,
                    safetyNote: nil
                ))
            } else if ta > 120 {
                whatIsGood.append("TA is high (\(ta.chemValue) ppm) but muriatic acid for pH will help lower it")
            } else {
                whatIsGood.append("TA is in range (\(ta.chemValue) ppm)")
            }
        }

        // --- CYA / Stabilizer ---
        if let cyaValue = reading.cya {
            if cyaValue < 30 {
                let deficit = 30.0 - cyaValue
                let stepsOf10 = deficit / 10.0
                let oz = stepsOf10 * cyaOzPer10PpmPer10kGal * volumeFactor
                actions.append(DosageAction(
                    chemical: .cya,
                    amountOz: oz,
                    amountFriendly: oz.friendlyWeight,
                    reason: "CYA is low (\(cyaValue.chemValue) ppm). Target: 30-50 ppm for outdoor pools",
                    urgency: .routine,
                    safetyNote: "Add CYA through skimmer sock. Dissolves slowly over days."
                ))
            } else if cyaValue > 80 {
                whatIsGood.append("CYA is high (\(cyaValue.chemValue) ppm). Only dilution lowers CYA")
            } else {
                whatIsGood.append("CYA is in range (\(cyaValue.chemValue) ppm)")
            }
        }

        // --- Water Clarity ---
        let hasGreenWater = reading.waterClarity == .green

        // --- Compute Status ---
        let status = StatusCalculator.status(
            fc: reading.fc,
            ph: reading.ph,
            ta: reading.ta,
            fcTarget: fcTarget,
            waterClarity: reading.waterClarity
        )

        // --- Summary ---
        let summary = buildSummary(status: status, actions: actions, hasGreenWater: hasGreenWater)

        // --- Retest Advice ---
        let retestAdvice: String
        switch status {
        case .urgent:
            retestAdvice = "Retest in 1-2 hours after treatment"
        case .attention:
            retestAdvice = "Retest tomorrow"
        case .good:
            retestAdvice = "Retest in 2-3 days"
        }

        return DosageOutput(
            actions: actions,
            status: status,
            summary: summary,
            whatIsGood: whatIsGood,
            retestAdvice: retestAdvice,
            engineVersion: "1.0.0"
        )
    }

    // MARK: - CYA Interpolation

    static func interpolatedFCTarget(forCYA cya: Double) -> FCTarget {
        let cyaInt = Int(cya.rounded())

        // Clamp to table bounds
        guard let first = cyaTargets.first, let last = cyaTargets.last else {
            return FCTarget(min: 1, target: 3, slam: 10)
        }

        if cyaInt <= first.cya { return first.target }
        if cyaInt >= last.cya { return last.target }

        // Find bracketing entries
        var lower = first
        var upper = first
        for entry in cyaTargets {
            if entry.cya <= cyaInt {
                lower = entry
            }
            if entry.cya >= cyaInt {
                upper = entry
                break
            }
        }

        if lower.cya == upper.cya { return lower.target }

        let fraction = Double(cyaInt - lower.cya) / Double(upper.cya - lower.cya)
        return FCTarget(
            min: lower.target.min + fraction * (upper.target.min - lower.target.min),
            target: lower.target.target + fraction * (upper.target.target - lower.target.target),
            slam: lower.target.slam + fraction * (upper.target.slam - lower.target.slam)
        )
    }

    // MARK: - Private Helpers

    private static func buildSummary(status: PoolStatus, actions: [DosageAction], hasGreenWater: Bool) -> String {
        if hasGreenWater {
            return "Your pool water is green. Begin SLAM process immediately."
        }
        switch status {
        case .urgent:
            return "Your pool needs immediate attention. \(actions.count) action\(actions.count == 1 ? "" : "s") required."
        case .attention:
            return "A few things need adjustment. \(actions.count) recommendation\(actions.count == 1 ? "" : "s")."
        case .good:
            if actions.isEmpty {
                return "Your pool looks great! All readings are in range."
            }
            return "Looking good overall with \(actions.count) minor suggestion\(actions.count == 1 ? "" : "s")."
        }
    }
}
