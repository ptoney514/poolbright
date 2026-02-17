import Foundation

/// Pure static computation of pool status based on chemical readings.
struct StatusCalculator {

    /// Determine overall pool status from individual readings.
    static func status(
        fc: Double?,
        ph: Double?,
        ta: Double?,
        fcTarget: DosageEngine.FCTarget,
        waterClarity: WaterClarity?
    ) -> PoolStatus {
        // Green water is always urgent
        if waterClarity == .green {
            return .urgent
        }

        var isUrgent = false
        var needsAttention = false

        // --- Free Chlorine ---
        if let fc = fc {
            if fc == 0 {
                isUrgent = true
            } else if fc < fcTarget.min {
                needsAttention = true
            }
        }

        // --- pH ---
        if let ph = ph {
            if ph < 7.0 || ph > 8.0 {
                isUrgent = true
            } else if ph < 7.2 || ph > 7.8 {
                needsAttention = true
            }
        }

        // --- Total Alkalinity ---
        if let ta = ta {
            if ta < 60 || ta > 160 {
                needsAttention = true
            } else if ta < 80 || ta > 120 {
                needsAttention = true
            }
        }

        // --- Water Clarity ---
        if let clarity = waterClarity {
            switch clarity {
            case .cloudy:
                needsAttention = true
            case .hazy:
                needsAttention = true
            case .clear, .green:
                break // green handled above, clear is fine
            }
        }

        if isUrgent { return .urgent }
        if needsAttention { return .attention }
        return .good
    }
}
