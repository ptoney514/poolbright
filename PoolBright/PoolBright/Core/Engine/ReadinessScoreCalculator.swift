import Foundation

struct ReadinessScoreCalculator {
    /// Weights: FC 35%, pH 30%, Alk 20%, CYA 15%
    static let weights: [ChemicalType: Int] = [
        .fc: 35,
        .ph: 30,
        .alk: 20,
        .cya: 15
    ]

    /// Calculate readiness score from evaluation results
    /// Score is 0-100, supports partial input (only scores chemicals that were tested)
    static func calculate(evaluations: [ChemicalType: EvaluationResult]) -> Int {
        var achievedPoints = 0
        var possiblePoints = 0

        for (type, weight) in weights {
            guard let eval = evaluations[type] else { continue }
            possiblePoints += weight
            switch eval.level {
            case .ok: achievedPoints += weight
            case .warn: achievedPoints += weight / 2
            case .crit: break // 0 points
            }
        }

        guard possiblePoints > 0 else { return 0 }
        return (achievedPoints * 100) / possiblePoints
    }

    /// Gauge color classification
    static func gaugeLevel(for score: Int) -> EvaluationLevel {
        if score >= 75 { return .ok }
        if score >= 45 { return .warn }
        return .crit
    }
}
