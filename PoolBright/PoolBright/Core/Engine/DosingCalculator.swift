import Foundation

/// Result of a dosing calculation
struct DosingResult: Hashable {
    let amount: Double
    let unit: String
    let alternateAmount: Double?
    let alternateUnit: String?
    let productName: String
    let poolNote: String
    let weatherTip: String?
    let isWrongDirection: Bool
    let warningMessage: String?

    var amountFormatted: String {
        if amount < 1 {
            return String(format: "%.2f", amount)
        } else if amount < 10 {
            return String(format: "%.1f", amount)
        }
        return String(format: "%.0f", amount)
    }

    var alternateFormatted: String? {
        guard let alt = alternateAmount, let altUnit = alternateUnit else { return nil }
        let formatted = alt < 1 ? String(format: "%.2f", alt) : String(format: "%.1f", alt)
        return "\(formatted) \(altUnit)"
    }
}

/// Pure dosing calculator — no side effects, fully testable
struct DosingCalculator {

    /// Calculate dosing for a specific product
    static func calculate(
        current: Double,
        target: Double,
        product: ChemicalProduct,
        poolGallons: Int,
        weather: WeatherSnapshot? = nil
    ) -> DosingResult {
        let volumeFactor = Double(poolGallons) / 10_000.0
        let diff = target - current

        // Wrong-direction guard
        let needsRaise = diff > 0
        if (needsRaise && product.direction == .lower) || (!needsRaise && product.direction == .raise) {
            let directionNeeded = needsRaise ? "raise" : "lower"
            let productDirection = product.direction == .raise ? "raises" : "lowers"
            return DosingResult(
                amount: 0,
                unit: product.unit,
                alternateAmount: nil,
                alternateUnit: nil,
                productName: product.name,
                poolNote: "For \(poolGallons.formatted()) gal pool",
                weatherTip: nil,
                isWrongDirection: true,
                warningMessage: "This product \(productDirection) \(product.chemicalType.displayName) — you need to \(directionNeeded) it. Pick a different product."
            )
        }

        // Already at or past target
        let absDiff = abs(diff)
        if absDiff < 0.05 {
            return DosingResult(
                amount: 0,
                unit: product.unit,
                alternateAmount: nil,
                alternateUnit: nil,
                productName: product.name,
                poolNote: "For \(poolGallons.formatted()) gal pool",
                weatherTip: nil,
                isWrongDirection: false,
                warningMessage: nil
            )
        }

        // Calculate amount
        let rawAmount = absDiff * product.factor * volumeFactor

        // Alternate units
        var altAmount: Double? = nil
        var altUnit: String? = nil
        if let divisor = product.alternateUnitDivisor, let unit = product.alternateUnit {
            altAmount = rawAmount / divisor
            altUnit = unit
        }

        // Weather tip
        let weatherTip = buildWeatherTip(for: product.chemicalType, weather: weather, direction: needsRaise ? .raise : .lower)

        return DosingResult(
            amount: rawAmount,
            unit: product.unit,
            alternateAmount: altAmount,
            alternateUnit: altUnit,
            productName: product.name,
            poolNote: "For \(poolGallons.formatted()) gal pool · \(product.notes ?? "")",
            weatherTip: weatherTip,
            isWrongDirection: false,
            warningMessage: nil
        )
    }

    // MARK: - Weather Tips

    private static func buildWeatherTip(
        for chemicalType: ChemicalType,
        weather: WeatherSnapshot?,
        direction: AdjustDirection
    ) -> String? {
        guard let weather else { return nil }

        switch chemicalType {
        case .fc:
            if weather.isHighUV {
                return "High UV today — chlorine demand is elevated. Consider adding in the evening when UV is low for maximum retention."
            }
            if weather.isHot {
                return "Hot forecast (\(Int(weather.tempF))°) — chlorine demand is elevated. Consider adding in the evening."
            }
            return nil
        case .ph:
            if direction == .lower {
                return "Add slowly with pump running. Muriatic acid is strong — add in small doses and retest."
            }
            return "Add slowly near a return jet. Retest in 4-6 hours."
        case .alk:
            return "Add with pump running. Retest next day."
        case .cya:
            return "CYA dissolves slowly — don't retest for 48 hours. Add via skimmer sock."
        case .cc:
            return nil
        }
    }
}
