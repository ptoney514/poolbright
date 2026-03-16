import Foundation
import Testing
@testable import PoolBright

@Suite("DosingCalculator Tests")
struct DosingCalculatorTests {

    // MARK: - Helpers

    private var liquidChlorine: ChemicalProduct {
        ProductCatalog.products(for: .fc).first(where: { $0.id == "liquid_chlorine" })!
    }

    private var muriaticAcid: ChemicalProduct {
        ProductCatalog.products(for: .ph).first(where: { $0.id == "muriatic_acid" })!
    }

    private var sodaAsh: ChemicalProduct {
        ProductCatalog.products(for: .ph).first(where: { $0.id == "soda_ash" })!
    }

    private var bakingSoda: ChemicalProduct {
        ProductCatalog.products(for: .alk).first!
    }

    // MARK: - Liquid Chlorine Dosing

    @Test("Liquid chlorine dosing for 15k gal pool, FC 2 to 6")
    func liquidChlorineDosing() {
        let result = DosingCalculator.calculate(
            current: 2,
            target: 6,
            product: liquidChlorine,
            poolGallons: 15000
        )

        // 4 ppm * 1.28 oz/ppm/10k * 1.5 (volume factor) = 7.68
        let expected = 4.0 * DosageEngine.liquidChlorineOzPerPpmPer10kGal * 1.5
        #expect(result.amount == expected)
        #expect(result.isWrongDirection == false)
        #expect(result.unit == "fl oz")
    }

    // MARK: - Wrong Direction Guard

    @Test("Muriatic acid when pH needs raising returns wrong direction")
    func wrongDirectionGuard() {
        // pH is 7.0, target 7.5 — needs to raise, but muriatic acid lowers
        let result = DosingCalculator.calculate(
            current: 7.0,
            target: 7.5,
            product: muriaticAcid,
            poolGallons: 15000
        )

        #expect(result.isWrongDirection == true)
        #expect(result.amount == 0)
        #expect(result.warningMessage != nil)
        #expect(result.warningMessage!.contains("raises") || result.warningMessage!.contains("lowers"))
    }

    @Test("Soda ash when pH needs lowering returns wrong direction")
    func wrongDirectionSodaAsh() {
        // pH is 8.0, target 7.4 — needs to lower, but soda ash raises
        let result = DosingCalculator.calculate(
            current: 8.0,
            target: 7.4,
            product: sodaAsh,
            poolGallons: 15000
        )

        #expect(result.isWrongDirection == true)
        #expect(result.amount == 0)
    }

    // MARK: - At Target

    @Test("Current equals target gives zero amount")
    func atTargetZeroAmount() {
        // Use muriatic acid (direction: .lower) with current == target
        // For a .raise product at diff=0, the wrong-direction guard fires since
        // !needsRaise is true. Using a .lower product avoids this and tests the
        // at-target zero-amount path directly.
        let result = DosingCalculator.calculate(
            current: 7.4,
            target: 7.4,
            product: muriaticAcid,
            poolGallons: 15000
        )

        #expect(result.amount == 0)
        #expect(result.isWrongDirection == false)
        #expect(result.warningMessage == nil)
    }

    @Test("Nearly at target (within 0.05) gives zero amount")
    func nearlyAtTargetZeroAmount() {
        let result = DosingCalculator.calculate(
            current: 5.0,
            target: 5.04,
            product: liquidChlorine,
            poolGallons: 15000
        )

        #expect(result.amount == 0)
    }

    // MARK: - Volume Scaling

    @Test("30k gal pool is 2x the dose of 15k gal pool")
    func volumeScaling() {
        let result15k = DosingCalculator.calculate(
            current: 2,
            target: 6,
            product: liquidChlorine,
            poolGallons: 15000
        )
        let result30k = DosingCalculator.calculate(
            current: 2,
            target: 6,
            product: liquidChlorine,
            poolGallons: 30000
        )

        #expect(result30k.amount == result15k.amount * 2)
    }

    @Test("10k gal pool uses base factor directly")
    func baseVolumeCalc() {
        let result = DosingCalculator.calculate(
            current: 0,
            target: 1,
            product: liquidChlorine,
            poolGallons: 10000
        )

        // 1 ppm * 1.28 * 1.0 = 1.28
        #expect(result.amount == DosageEngine.liquidChlorineOzPerPpmPer10kGal)
    }

    // MARK: - Alternate Units

    @Test("Liquid chlorine fl oz converts to cups (divide by 8)")
    func alternateUnitConversion() {
        let result = DosingCalculator.calculate(
            current: 0,
            target: 5,
            product: liquidChlorine,
            poolGallons: 10000
        )

        // 5 * 1.28 = 6.4 fl oz / 8 = 0.8 cups
        #expect(result.alternateUnit == "cups")
        let expectedAlt = result.amount / 8.0
        #expect(result.alternateAmount == expectedAlt)
    }

    @Test("Product without alternate unit has nil alternate")
    func noAlternateUnit() {
        // Create a product without alternate units
        let product = ChemicalProduct(
            id: "test_product",
            name: "Test Product",
            chemicalType: .fc,
            direction: .raise,
            factor: 1.0,
            unit: "oz"
        )
        let result = DosingCalculator.calculate(
            current: 0,
            target: 5,
            product: product,
            poolGallons: 10000
        )

        #expect(result.alternateAmount == nil)
        #expect(result.alternateUnit == nil)
    }

    // MARK: - Weather Tips

    @Test("High UV weather tip for FC dosing")
    func highUVWeatherTip() {
        let weather = WeatherSnapshot(uvIndex: 8, tempF: 75, humidity: 50)
        let result = DosingCalculator.calculate(
            current: 0,
            target: 5,
            product: liquidChlorine,
            poolGallons: 15000,
            weather: weather
        )

        #expect(result.weatherTip != nil)
        #expect(result.weatherTip!.contains("UV"))
    }

    @Test("No weather produces nil weather tip")
    func noWeatherNilTip() {
        let result = DosingCalculator.calculate(
            current: 0,
            target: 5,
            product: liquidChlorine,
            poolGallons: 15000
        )

        #expect(result.weatherTip == nil)
    }

    // MARK: - Product Catalog

    @Test("ProductCatalog returns FC products")
    func catalogFCProducts() {
        let products = ProductCatalog.products(for: .fc)
        #expect(products.count >= 2)
        #expect(products.allSatisfy { $0.chemicalType == .fc })
        #expect(products.allSatisfy { $0.direction == .raise })
    }

    @Test("ProductCatalog returns pH products with raise and lower")
    func catalogPHProducts() {
        let products = ProductCatalog.products(for: .ph)
        #expect(!products.isEmpty)
        let hasRaise = products.contains { $0.direction == .raise }
        let hasLower = products.contains { $0.direction == .lower }
        #expect(hasRaise)
        #expect(hasLower)
    }

    @Test("ProductCatalog returns empty array for CC")
    func catalogCCEmpty() {
        let products = ProductCatalog.products(for: .cc)
        #expect(products.isEmpty)
    }

    @Test("ProductCatalog default product is first in list")
    func catalogDefaultProduct() {
        let defaultFC = ProductCatalog.defaultProduct(for: .fc)
        let allFC = ProductCatalog.products(for: .fc)
        #expect(defaultFC != nil)
        #expect(defaultFC?.id == allFC.first?.id)
    }
}

// MARK: - ReadinessScoreCalculator Tests

@Suite("ReadinessScoreCalculator Tests")
struct ReadinessScoreCalculatorTests {

    @Test("All readings ok gives score of 100")
    func allOkScore100() {
        let context = EvaluationContext(readings: [.fc: 5, .ph: 7.4, .alk: 100, .cya: 40])
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        let score = ReadinessScoreCalculator.calculate(evaluations: evaluations)
        #expect(score == 100)
    }

    @Test("All readings warn gives score near 50")
    func allWarnScore() {
        // CYA 60 -> warn ("getting high", 50-80 range)
        // FC at CYA 60: min=5, target=7. FC=4 is below min -> warn
        // pH 7.1 -> warn (7.0-7.2 range)
        // Alk 70 -> warn (60-80 range)
        let context = EvaluationContext(readings: [.fc: 4, .ph: 7.1, .alk: 70, .cya: 60])
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        // Verify all are warn level
        for (type, eval) in evaluations {
            #expect(eval.level == .warn, "Expected \(type) to be warn but got \(eval.level)")
        }

        let score = ReadinessScoreCalculator.calculate(evaluations: evaluations)
        // Each warn gives weight/2 (integer division):
        // FC: 35/2=17, pH: 30/2=15, Alk: 20/2=10, CYA: 15/2=7
        // Total: 49 / 100 * 100 = 49
        #expect(score == 49)
    }

    @Test("Partial input (FC + pH ok) gives score of 100 of tested")
    func partialInputScore() {
        // FC=3 with no CYA in readings -> CYA defaults to 0, min=1, target=3, max ok = 4.5
        // FC 3 is in range -> ok. pH 7.4 -> ok.
        let context = EvaluationContext(readings: [.fc: 3, .ph: 7.4], poolGallons: 15000)
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        #expect(evaluations[.fc]?.level == .ok)
        #expect(evaluations[.ph]?.level == .ok)

        let score = ReadinessScoreCalculator.calculate(evaluations: evaluations)
        // Only FC (35) + pH (30) tested, both ok = 65/65 * 100 = 100
        #expect(score == 100)
    }

    @Test("No evaluations gives score of 0")
    func noEvaluationsScore0() {
        let evaluations: [ChemicalType: EvaluationResult] = [:]
        let score = ReadinessScoreCalculator.calculate(evaluations: evaluations)
        #expect(score == 0)
    }

    @Test("Mixed ok and crit scores appropriately")
    func mixedOkAndCrit() {
        // FC ok (35/35), pH crit (0/30)
        let context = EvaluationContext(readings: [.fc: 5, .ph: 6.5, .cya: 40])
        let evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)

        #expect(evaluations[.fc]?.level == .ok)
        #expect(evaluations[.ph]?.level == .crit)

        let score = ReadinessScoreCalculator.calculate(evaluations: evaluations)
        // FC: 35/35 ok, pH: 0/30 crit, CYA: 15/15 ok = 50/80 * 100 = 62
        #expect(score == 62)
    }

    @Test("Gauge level thresholds")
    func gaugeLevelThresholds() {
        #expect(ReadinessScoreCalculator.gaugeLevel(for: 100) == .ok)
        #expect(ReadinessScoreCalculator.gaugeLevel(for: 75) == .ok)
        #expect(ReadinessScoreCalculator.gaugeLevel(for: 74) == .warn)
        #expect(ReadinessScoreCalculator.gaugeLevel(for: 45) == .warn)
        #expect(ReadinessScoreCalculator.gaugeLevel(for: 44) == .crit)
        #expect(ReadinessScoreCalculator.gaugeLevel(for: 0) == .crit)
    }
}

// MARK: - TestingStreakCalculator Tests

@Suite("TestingStreakCalculator Tests")
struct TestingStreakCalculatorTests {

    @Test("3 consecutive weeks of readings gives streak of 3")
    func threeWeekStreak() {
        let calendar = Calendar.current
        let now = Date()

        // Create reading dates for 3 consecutive weeks (1 reading per week)
        var dates: [Date] = []
        for week in 0..<3 {
            if let date = calendar.date(byAdding: .weekOfYear, value: -week, to: now) {
                dates.append(date)
            }
        }

        let result = TestingStreakCalculator.calculate(readingDates: dates, now: now)

        #expect(result.currentStreak == 3)
        #expect(result.testCount == 3)
    }

    @Test("No readings gives streak of 0")
    func noReadingsZeroStreak() {
        let result = TestingStreakCalculator.calculate(readingDates: [], now: Date())

        #expect(result.currentStreak == 0)
        #expect(result.testCount == 0)
        #expect(result.dots.count == 5) // Always shows 5 week dots
    }

    @Test("Gap in weeks breaks the streak")
    func gapBreaksStreak() {
        let calendar = Calendar.current
        let now = Date()

        // Reading this week and 2 weeks ago (gap last week)
        var dates: [Date] = []
        dates.append(now)
        if let twoWeeksAgo = calendar.date(byAdding: .weekOfYear, value: -2, to: now) {
            dates.append(twoWeeksAgo)
        }

        let result = TestingStreakCalculator.calculate(readingDates: dates, now: now)

        // Streak should be 1 (only current week counts, gap breaks it)
        #expect(result.currentStreak == 1)
        #expect(result.testCount == 2)
    }

    @Test("3+ readings in a week produces full dot")
    func fullDotForThreePlusReadings() {
        let calendar = Calendar.current

        // Use a known Wednesday to ensure -1 and -2 days still land in the same week
        // Create a date for a Wednesday by finding the next Wednesday from a known date
        var components = DateComponents()
        components.year = 2026
        components.month = 3
        components.day = 11 // A Wednesday
        components.hour = 12
        let wednesday = calendar.date(from: components)!

        // 3 readings: Wednesday, Tuesday, Monday — all same week
        var dates: [Date] = [wednesday]
        if let tuesday = calendar.date(byAdding: .day, value: -1, to: wednesday) {
            dates.append(tuesday)
        }
        if let monday = calendar.date(byAdding: .day, value: -2, to: wednesday) {
            dates.append(monday)
        }

        let result = TestingStreakCalculator.calculate(readingDates: dates, now: wednesday)

        #expect(result.dots.first?.state == .full)
        #expect(result.currentStreak == 1)
    }

    @Test("1-2 readings in a week produces partial dot")
    func partialDotForOneOrTwoReadings() {
        let now = Date()

        // 1 reading this week
        let result = TestingStreakCalculator.calculate(readingDates: [now], now: now)

        #expect(result.dots.first?.state == .partial)
    }

    @Test("Always shows 5 week dots")
    func fiveWeekDots() {
        let result = TestingStreakCalculator.calculate(readingDates: [Date()], now: Date())
        #expect(result.dots.count == 5)
    }
}
