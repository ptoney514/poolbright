import Foundation

struct TestingSuggestionEngine {

    /// Analyze current readings and evaluations to suggest additional tests
    static func suggest(
        readings: [ChemicalType: Double],
        evaluations: [ChemicalType: EvaluationResult]
    ) -> SuggestionResult? {
        // Only suggest after 2+ chemicals entered
        let enteredPrimary = ChemicalType.gridChemicals.filter { readings[$0] != nil }
        guard enteredPrimary.count >= 2 else { return nil }

        // If FC is low/warn and CYA not tested, suggest CYA
        if let fcEval = evaluations[.fc], fcEval.level != .ok, readings[.cya] == nil {
            return SuggestionResult(
                suggestedChemical: .cya,
                reason: "Your chlorine is low — test CYA to check if UV exposure is the root cause.",
                explanation: "Low CYA means UV destroys chlorine faster. Knowing your CYA level helps determine the right FC target."
            )
        }

        // If pH is off and Alk not tested, suggest Alk
        if let phEval = evaluations[.ph], phEval.level != .ok, readings[.alk] == nil {
            return SuggestionResult(
                suggestedChemical: .alk,
                reason: "Your pH needs attention — test alkalinity to understand why.",
                explanation: "Alkalinity acts as a pH buffer. Low alkalinity causes pH instability, making adjustments less effective."
            )
        }

        // If Alk is off and pH not tested, suggest pH
        if let alkEval = evaluations[.alk], alkEval.level != .ok, readings[.ph] == nil {
            return SuggestionResult(
                suggestedChemical: .ph,
                reason: "Alkalinity needs attention — test pH to see the full picture.",
                explanation: "pH and alkalinity are closely linked. Knowing both helps determine the right treatment approach."
            )
        }

        return nil
    }
}
