import Testing
@testable import PoolBright

@Suite("Cross-Reference & Suggestion Tests")
struct CrossReferenceTests {

    // MARK: - FC + CYA Cross-Reference

    @Test("Low FC with low CYA mentions CYA as root cause and includes crossRef tag")
    func lowFCLowCYACrossRef() {
        // CYA 20 -> min FC = 2, target FC = 3. FC 1 is below min -> warn
        // CYA 20 < 30 triggers cross-ref
        let context = EvaluationContext(readings: [.fc: 1, .cya: 20])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 1, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.crossRef))
        #expect(result.feedback.contains("Low CYA"))
        #expect(result.feedback.contains("UV destroys chlorine"))
    }

    @Test("Low FC with adequate CYA does not include crossRef tag")
    func lowFCAdequateCYANoCrossRef() {
        let context = EvaluationContext(readings: [.fc: 2, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 2, context: context)

        #expect(result.level == .warn)
        #expect(!result.tags.contains(.crossRef))
    }

    // MARK: - pH + FC Cross-Reference

    @Test("pH ok with FC ok mentions chlorine effectiveness")
    func phOkFCOkMentionsEffectiveness() {
        let context = EvaluationContext(readings: [.ph: 7.4, .fc: 5, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 7.4, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.crossRef))
        #expect(result.feedback.contains("Chlorine is most effective"))
    }

    @Test("High pH with low FC compounds the problem")
    func highPHLowFCCrossRef() {
        // pH 7.7 is warn range (7.6-7.8), FC 2 is low for CYA 40
        let context = EvaluationContext(readings: [.ph: 7.7, .fc: 2, .cya: 40])
        let result = ChemicalEvaluationEngine.evaluate(type: .ph, value: 7.7, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.crossRef))
        #expect(result.feedback.contains("compounds the problem"))
    }

    // MARK: - Alk + pH Cross-Reference

    @Test("Low Alk with unstable pH mentions pH instability")
    func lowAlkUnstablepHCrossRef() {
        // Alk 70 is warn (60-80 range), pH 7.1 is slightly low
        let context = EvaluationContext(readings: [.alk: 70, .ph: 7.1])
        let result = ChemicalEvaluationEngine.evaluate(type: .alk, value: 70, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.crossRef))
        #expect(result.feedback.contains("pH instability") || result.feedback.contains("pH"))
    }

    @Test("Alk ok with pH ok mentions stable pH")
    func alkOkPHOkStable() {
        let context = EvaluationContext(readings: [.alk: 100, .ph: 7.4])
        let result = ChemicalEvaluationEngine.evaluate(type: .alk, value: 100, context: context)

        #expect(result.level == .ok)
        #expect(result.tags.contains(.crossRef))
        #expect(result.feedback.contains("pH is stable"))
    }

    // MARK: - CYA + FC Cross-Reference

    @Test("Very low CYA with low FC mentions root cause")
    func veryLowCYALowFCRootCause() {
        let context = EvaluationContext(readings: [.cya: 10, .fc: 2])
        let result = ChemicalEvaluationEngine.evaluate(type: .cya, value: 10, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.crossRef))
        #expect(result.feedback.contains("root cause") || result.feedback.contains("low chlorine"))
    }

    // MARK: - Testing Suggestions

    @Test("FC warn with CYA missing suggests testing CYA")
    func fcWarnSuggestsCYA() {
        // FC 0 with no CYA in readings -> FC evaluates as crit (FC is 0)
        // CYA is not in readings -> suggestion engine should suggest CYA
        let readings: [ChemicalType: Double] = [.fc: 0, .ph: 7.4]
        let context = EvaluationContext(readings: readings)
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        let suggestion = TestingSuggestionEngine.suggest(readings: readings, evaluations: evaluations)

        #expect(suggestion != nil)
        #expect(suggestion?.suggestedChemical == .cya)
        #expect(suggestion?.reason.contains("chlorine") == true)
    }

    @Test("pH warn with Alk missing suggests testing Alk")
    func phWarnSuggestsAlk() {
        // pH 7.1 is warn. FC 3 with CYA 40 -> min 3, FC is in range (ok).
        // FC is ok so FC-CYA suggestion won't fire. pH is warn + alk missing -> suggests alk.
        let readings: [ChemicalType: Double] = [.ph: 7.1, .fc: 3, .cya: 40]
        let context = EvaluationContext(readings: readings, poolGallons: 15000)
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        let suggestion = TestingSuggestionEngine.suggest(readings: readings, evaluations: evaluations)

        #expect(suggestion != nil)
        #expect(suggestion?.suggestedChemical == .alk)
        #expect(suggestion?.reason.contains("alkalinity") == true)
    }

    @Test("Only 1 reading entered returns no suggestion")
    func singleReadingNoSuggestion() {
        let readings: [ChemicalType: Double] = [.fc: 2]
        let context = EvaluationContext(readings: readings)
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        let suggestion = TestingSuggestionEngine.suggest(readings: readings, evaluations: evaluations)

        #expect(suggestion == nil)
    }

    @Test("All readings ok returns no suggestion")
    func allOkNoSuggestion() {
        let readings: [ChemicalType: Double] = [.fc: 5, .ph: 7.4, .alk: 100, .cya: 40]
        let context = EvaluationContext(readings: readings)
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        let suggestion = TestingSuggestionEngine.suggest(readings: readings, evaluations: evaluations)

        #expect(suggestion == nil)
    }

    // MARK: - Weather Cross-References

    @Test("Low CYA with high UV mentions UV degradation")
    func lowCYAHighUVCrossRef() {
        let weather = WeatherSnapshot(uvIndex: 9, tempF: 90, humidity: 50)
        let context = EvaluationContext(readings: [.cya: 10, .fc: 2], weather: weather)
        let result = ChemicalEvaluationEngine.evaluate(type: .cya, value: 10, context: context)

        #expect(result.level == .crit)
        #expect(result.tags.contains(.uv))
        #expect(result.feedback.contains("UV"))
    }

    @Test("Low FC with high UV and hot weather adds both tags")
    func lowFCWeatherTags() {
        let weather = WeatherSnapshot(uvIndex: 8, tempF: 90, humidity: 60)
        let context = EvaluationContext(readings: [.fc: 2, .cya: 40], weather: weather)
        let result = ChemicalEvaluationEngine.evaluate(type: .fc, value: 2, context: context)

        #expect(result.level == .warn)
        #expect(result.tags.contains(.uv))
        #expect(result.tags.contains(.temp))
    }
}
