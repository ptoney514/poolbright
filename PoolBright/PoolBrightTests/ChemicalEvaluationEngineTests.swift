import Testing
@testable import PoolBright

@Suite("ChemicalEvaluationEngine Tests")
struct ChemicalEvaluationEngineTests {

    // MARK: - Free Chlorine

    @Test("FC 0 is critical with action tag")
    func fcZeroIsCrit() {
        let context = EvaluationContext(readings: [.fc: 0, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 0, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.action))
        #expect(result.feedback.contains("immediately"))
    }

    @Test("FC at CYA-adjusted minimum is ok")
    func fcAtMinIsOk() {
        // CYA 0 -> min FC = 1, target = 3. FC = 1 should be in range.
        let context = EvaluationContext(readings: [.fc: 1, .cya: 0])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 1, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.stable))
    }

    @Test("FC below CYA-adjusted minimum is warn with action tag")
    func fcBelowMinIsWarn() {
        // CYA 40 -> min FC = 3. FC = 2 is below minimum.
        let context = EvaluationContext(readings: [.fc: 2, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 2, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.action))
        #expect(result.dosingAdvice != nil)
    }

    @Test("FC in range with high UV adds uv tag")
    func fcOkWithHighUVAddsTag() {
        let weather = WeatherSnapshot(uvIndex: 8, tempF: 80, humidity: 50)
        let context = EvaluationContext(readings: [.fc: 5, .cya: 40], weather: weather)
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 5, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.uv))
        #expect(result.feedback.contains("UV"))
    }

    @Test("FC above target range is warn")
    func fcAboveTargetIsWarn() {
        // CYA 40 -> target = 5, max ok range = target * 1.5 = 7.5. FC = 10 is above.
        let context = EvaluationContext(readings: [.fc: 10, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 10, context: context)

        #expect(result.level == .warn)
        #expect(result.feedback.contains("above"))
    }

    // MARK: - pH

    @Test("pH 7.4 is ok")
    func phIdealIsOk() {
        let context = EvaluationContext(readings: [.ph: 7.4])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 7.4, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.stable))
    }

    @Test("pH 6.8 is critical")
    func phVeryLowIsCrit() {
        let context = EvaluationContext(readings: [.ph: 6.8])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 6.8, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.action))
        #expect(result.feedback.contains("critically low"))
    }

    @Test("pH 8.2 is critical")
    func phVeryHighIsCrit() {
        let context = EvaluationContext(readings: [.ph: 8.2])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 8.2, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.action))
        #expect(result.feedback.contains("too high"))
    }

    @Test("pH 7.1 is warn")
    func phSlightlyLowIsWarn() {
        let context = EvaluationContext(readings: [.ph: 7.1])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 7.1, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.action))
    }

    @Test("pH 7.7 is warn")
    func phSlightlyHighIsWarn() {
        let context = EvaluationContext(readings: [.ph: 7.7])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 7.7, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.action))
    }

    // MARK: - Alkalinity

    @Test("Alk 100 is ok")
    func alkIdealIsOk() {
        let context = EvaluationContext(readings: [.alk: 100])
        let result = ChemicalEvaluationEngine.evaluate(type: .alk, value: 100, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.stable))
    }

    @Test("Alk 50 is critical")
    func alkVeryLowIsCrit() {
        let context = EvaluationContext(readings: [.alk: 50])
        let result = ChemicalEvaluationEngine.evaluate(type: .alk, value: 50, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.action))
        #expect(result.feedback.contains("very low"))
    }

    @Test("Alk 70 is warn")
    func alkSlightlyLowIsWarn() {
        let context = EvaluationContext(readings: [.alk: 70])
        let result = ChemicalEvaluationEngine.evaluate(type: .alk, value: 70, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.action))
    }

    // MARK: - CYA

    @Test("CYA 40 is ok")
    func cyaIdealIsOk() {
        let context = EvaluationContext(readings: [.cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .cya, value: 40, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.stable))
    }

    @Test("CYA 10 is critical with action tag")
    func cyaVeryLowIsCrit() {
        let context = EvaluationContext(readings: [.cya: 10])
        let result = ChemicalEvaluationEngine.evaluate(type: .cya, value: 10, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.action))
        #expect(result.dosingAdvice != nil)
    }

    @Test("CYA 90 is critical — chlorine lock risk")
    func cyaVeryHighIsCrit() {
        let context = EvaluationContext(readings: [.cya: 90])
        let result = ChemicalEvaluationEngine.evaluate(type: .cya, value: 90, context: context)

        #expect(result.level == .crit)
        #expect(result.feedback.contains("chlorine lock"))
    }

    @Test("CYA 25 is warn — marginal UV protection")
    func cyaMarginalIsWarn() {
        let context = EvaluationContext(readings: [.cya: 25])
        let result = ChemicalEvaluationEngine.evaluate(type: .cya, value: 25, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.action))
    }

    // MARK: - evaluateAll

    @Test("evaluateAll returns results for all entered readings")
    func evaluateAllReturnsAllEntered() {
        let context = EvaluationContext(readings: [.fc: 5, .ph: 7.4, .alk: 100, .cya: 40])
        let results = ChemicalEvaluationEngine.evaluateAll(context: context)

        #expect(results.count == 4)
        #expect(results[.fc] != nil)
        #expect(results[.ph] != nil)
        #expect(results[.alk] != nil)
        #expect(results[.cya] != nil)
    }

    @Test("evaluateAll with partial readings only returns entered chemicals")
    func evaluateAllPartialInput() {
        let context = EvaluationContext(readings: [.fc: 3, .ph: 7.4])
        let results = ChemicalEvaluationEngine.evaluateAll(context: context)

        #expect(results.count == 2)
        #expect(results[.alk] == nil)
        #expect(results[.cya] == nil)
    }

    // MARK: - Score contribution

    @Test("FC ok gives max score contribution of 35")
    func fcOkMaxScore() {
        let context = EvaluationContext(readings: [.fc: 5, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 5, context: context)

        #expect(result.scoreContribution == 35)
        #expect(result.maxScore == 35)
    }

    @Test("FC warn gives half score contribution")
    func fcWarnHalfScore() {
        let context = EvaluationContext(readings: [.fc: 2, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 2, context: context)

        #expect(result.level == .warn)
        #expect(result.scoreContribution == 17) // 35 / 2 = 17 (integer division)
    }

    @Test("FC crit gives zero score contribution")
    func fcCritZeroScore() {
        let context = EvaluationContext(readings: [.fc: 0, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 0, context: context)

        #expect(result.level == .crit)
        #expect(result.scoreContribution == 0)
    }
}
