import Foundation

struct ChemicalEvaluationEngine {

    // MARK: - Public API

    /// Evaluate a single chemical reading in context
    static func evaluate(type: ChemicalType, value: Double, context: EvaluationContext) -> EvaluationResult {
        switch type {
        case .fc: evaluateFC(value: value, context: context)
        case .cc: evaluateCC(value: value, context: context)
        case .ph: evaluatePH(value: value, context: context)
        case .alk: evaluateAlk(value: value, context: context)
        case .cya: evaluateCYA(value: value, context: context)
        }
    }

    /// Evaluate all entered readings and return results
    static func evaluateAll(context: EvaluationContext) -> [ChemicalType: EvaluationResult] {
        var results: [ChemicalType: EvaluationResult] = [:]
        for (type, value) in context.readings {
            results[type] = evaluate(type: type, value: value, context: context)
        }
        return results
    }

    // MARK: - Free Chlorine

    private static func evaluateFC(value: Double, context: EvaluationContext) -> EvaluationResult {
        let cya = context.readings[.cya] ?? 0
        let fcTarget = DosageEngine.interpolatedFCTarget(forCYA: cya)
        var tags: [FeedbackTag] = []
        var feedback: String
        var dosingAdvice: String? = nil
        let level: EvaluationLevel
        let maxScore = 35

        if value >= fcTarget.min && value <= fcTarget.target * 1.5 {
            level = .ok
            feedback = "FC \(value.chemValue) ppm is in range for your CYA level."
            tags.append(.stable)
            if let weather = context.weather, weather.isHighUV {
                feedback += " Watch for UV burn-off today."
                tags.append(.uv)
            }
        } else if value < fcTarget.min {
            let deficit = fcTarget.target - value
            if value == 0 {
                level = .crit
                feedback = "FC is 0 — add chlorine immediately to prevent algae."
                tags.append(.action)
            } else {
                level = .warn
                feedback = "FC \(value.chemValue) ppm is below minimum (\(fcTarget.min.chemValue) ppm for CYA \(cya.chemValue)). Target: \(fcTarget.target.chemValue) ppm."
                tags.append(.action)
            }
            dosingAdvice = "Raise FC by \(deficit.chemValue) ppm"

            // Cross-ref: low CYA may be root cause
            if let cyaVal = context.readings[.cya], cyaVal < 30 {
                feedback += " Low CYA (\(cyaVal.chemValue)) means UV destroys chlorine faster."
                tags.append(.crossRef)
            }
            if let weather = context.weather {
                if weather.isHighUV { tags.append(.uv) }
                if weather.isHot { tags.append(.temp) }
            }
        } else {
            level = .warn
            feedback = "FC \(value.chemValue) ppm is above target range. Let it drop naturally."
            tags.append(.stable)
        }

        let score: Int
        switch level {
        case .ok: score = maxScore
        case .warn: score = maxScore / 2
        case .crit: score = 0
        }

        return EvaluationResult(chemicalType: .fc, level: level, scoreContribution: score, maxScore: maxScore, feedback: feedback, tags: tags, dosingAdvice: dosingAdvice)
    }

    // MARK: - Combined Chlorine

    private static func evaluateCC(value: Double, context: EvaluationContext) -> EvaluationResult {
        var tags: [FeedbackTag] = []
        let level: EvaluationLevel
        let feedback: String
        var dosingAdvice: String? = nil

        if value <= 0.5 {
            level = .ok
            feedback = "CC \(value.chemValue) ppm — no chloramine issues."
            tags.append(.stable)
        } else if value <= 1.0 {
            level = .warn
            feedback = "CC \(value.chemValue) ppm — slightly elevated. Consider shock treatment if persistent."
            dosingAdvice = "Monitor or shock treat"
            tags.append(.action)
        } else {
            level = .crit
            feedback = "CC \(value.chemValue) ppm — high chloramines. SLAM/shock treatment recommended."
            dosingAdvice = "Shock treatment needed"
            tags.append(.action)
        }

        return EvaluationResult(chemicalType: .cc, level: level, scoreContribution: 0, maxScore: 0, feedback: feedback, tags: tags, dosingAdvice: dosingAdvice)
    }

    // MARK: - pH

    private static func evaluatePH(value: Double, context: EvaluationContext) -> EvaluationResult {
        var tags: [FeedbackTag] = []
        let level: EvaluationLevel
        var feedback: String
        var dosingAdvice: String? = nil
        let maxScore = 30

        if value >= 7.2 && value <= 7.6 {
            level = .ok
            feedback = "pH \(value.chemValue) is ideal."
            tags.append(.stable)
            // Cross-ref FC
            if let fc = context.readings[.fc], fc >= 2 {
                feedback += " Chlorine is most effective at this pH."
                tags.append(.crossRef)
            }
        } else if value >= 7.0 && value < 7.2 {
            level = .warn
            feedback = "pH \(value.chemValue) is slightly low."
            dosingAdvice = "Raise pH with soda ash or borax"
            tags.append(.action)
        } else if value > 7.6 && value <= 7.8 {
            level = .warn
            feedback = "pH \(value.chemValue) is slightly high. Chlorine effectiveness drops above 7.6."
            dosingAdvice = "Lower pH with muriatic acid"
            tags.append(.action)
            if let fc = context.readings[.fc], fc < 4 {
                feedback += " With low FC, high pH compounds the problem."
                tags.append(.crossRef)
            }
        } else if value < 7.0 {
            level = .crit
            feedback = "pH \(value.chemValue) is critically low — can damage equipment and irritate skin."
            dosingAdvice = "Raise pH immediately"
            tags.append(.action)
        } else {
            level = .crit
            feedback = "pH \(value.chemValue) is too high — chlorine is nearly inactive above 8.0."
            dosingAdvice = "Lower pH with muriatic acid"
            tags.append(.action)
        }

        if let weather = context.weather, weather.isHot {
            tags.append(.temp)
        }

        let score: Int
        switch level {
        case .ok: score = maxScore
        case .warn: score = maxScore / 2
        case .crit: score = 0
        }

        return EvaluationResult(chemicalType: .ph, level: level, scoreContribution: score, maxScore: maxScore, feedback: feedback, tags: tags, dosingAdvice: dosingAdvice)
    }

    // MARK: - Alkalinity

    private static func evaluateAlk(value: Double, context: EvaluationContext) -> EvaluationResult {
        var tags: [FeedbackTag] = []
        let level: EvaluationLevel
        var feedback: String
        var dosingAdvice: String? = nil
        let maxScore = 20

        if value >= 80 && value <= 120 {
            level = .ok
            feedback = "Alkalinity \(value.chemValue) ppm — good buffer."
            tags.append(.stable)
            if let ph = context.readings[.ph], ph >= 7.2 && ph <= 7.6 {
                feedback += " This is why your pH is stable."
                tags.append(.crossRef)
            }
        } else if value >= 60 && value < 80 {
            level = .warn
            feedback = "Alkalinity \(value.chemValue) ppm — buffer is weak, pH may be unstable."
            dosingAdvice = "Raise with baking soda"
            tags.append(.action)
            if let ph = context.readings[.ph], ph < 7.2 || ph > 7.8 {
                feedback += " Your pH instability may be linked to low alkalinity."
                tags.append(.crossRef)
            }
        } else if value < 60 {
            level = .crit
            feedback = "Alkalinity \(value.chemValue) ppm — very low buffer. pH will swing wildly."
            dosingAdvice = "Raise alkalinity with baking soda"
            tags.append(.action)
        } else if value > 120 && value <= 150 {
            level = .warn
            feedback = "Alkalinity \(value.chemValue) ppm — slightly high, may push pH up."
            tags.append(.stable)
        } else {
            level = .warn
            feedback = "Alkalinity \(value.chemValue) ppm — high. May cause scaling and pH drift."
            tags.append(.action)
        }

        let score: Int
        switch level {
        case .ok: score = maxScore
        case .warn: score = maxScore / 2
        case .crit: score = 0
        }

        return EvaluationResult(chemicalType: .alk, level: level, scoreContribution: score, maxScore: maxScore, feedback: feedback, tags: tags, dosingAdvice: dosingAdvice)
    }

    // MARK: - CYA

    private static func evaluateCYA(value: Double, context: EvaluationContext) -> EvaluationResult {
        var tags: [FeedbackTag] = []
        let level: EvaluationLevel
        var feedback: String
        var dosingAdvice: String? = nil
        let maxScore = 15

        if value >= 30 && value <= 50 {
            level = .ok
            feedback = "CYA \(value.chemValue) ppm — UV shield active."
            tags.append(.stable)
            if let weather = context.weather, weather.isHighUV {
                feedback += " Especially important with UV \(weather.uvIndex) today."
                tags.append(.uv)
            }
        } else if value > 50 && value <= 80 {
            level = .warn
            feedback = "CYA \(value.chemValue) ppm — getting high. Raises the FC target needed."
            tags.append(.stable)
        } else if value > 80 {
            level = .crit
            feedback = "CYA \(value.chemValue) ppm — chlorine lock risk. Only fix is partial drain/dilution."
            tags.append(.action)
        } else if value >= 20 && value < 30 {
            level = .warn
            feedback = "CYA \(value.chemValue) ppm — UV protection is marginal."
            dosingAdvice = "Raise CYA to 30-50 ppm"
            tags.append(.action)
            if let weather = context.weather, weather.isHighUV {
                tags.append(.uv)
            }
        } else {
            level = .crit
            feedback = "CYA \(value.chemValue) ppm — chlorine is unprotected from UV."
            dosingAdvice = "Add stabilizer to protect chlorine"
            tags.append(.action)
            if let fc = context.readings[.fc], fc < 4 {
                feedback += " This is likely the root cause of your low chlorine."
                tags.append(.crossRef)
            }
            if let weather = context.weather, weather.isHighUV {
                feedback += " At UV \(weather.uvIndex), unshielded chlorine loses ~90% in 2 hours."
                tags.append(.uv)
            }
        }

        let score: Int
        switch level {
        case .ok: score = maxScore
        case .warn: score = maxScore / 2
        case .crit: score = 0
        }

        return EvaluationResult(chemicalType: .cya, level: level, scoreContribution: score, maxScore: maxScore, feedback: feedback, tags: tags, dosingAdvice: dosingAdvice)
    }
}
