import Testing
@testable import PoolBright

@Suite("DosageEngine Tests")
struct DosageEngineTests {

    // MARK: - Helper

    private func makePool(volumeGallons: Int = 10_000) -> Pool {
        Pool(name: "Test Pool", volumeGallons: volumeGallons)
    }

    private func makeReading(
        pool: Pool? = nil,
        fc: Double? = nil,
        ph: Double? = nil,
        ta: Double? = nil,
        cya: Double? = nil,
        waterClarity: WaterClarity? = .clear
    ) -> Reading {
        Reading(
            pool: pool,
            fc: fc,
            ph: ph,
            ta: ta,
            cya: cya,
            waterClarity: waterClarity
        )
    }

    // MARK: - FC = 0 is urgent

    @Test("FC of 0 produces urgent status")
    func fcZeroIsUrgent() {
        let pool = makePool()
        let reading = makeReading(pool: pool, fc: 0, ph: 7.4, ta: 100, cya: 40)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        #expect(output.status == .urgent)
        #expect(output.actions.contains { $0.chemical == .liquidChlorine })
        #expect(output.actions.first(where: { $0.chemical == .liquidChlorine })?.urgency == .now)
    }

    // MARK: - All in range is good

    @Test("All readings in range produces good status")
    func allInRangeIsGood() {
        let pool = makePool()
        // CYA 40: min=3, target=5. FC=5 is in range.
        let reading = makeReading(pool: pool, fc: 5, ph: 7.4, ta: 100, cya: 40)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        #expect(output.status == .good)
        #expect(output.whatIsGood.count >= 3)
    }

    // MARK: - High pH recommends acid

    @Test("High pH of 8.2 recommends muriatic acid")
    func highPhRecommendsAcid() {
        let pool = makePool()
        let reading = makeReading(pool: pool, fc: 5, ph: 8.2, ta: 100, cya: 40)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        let acidAction = output.actions.first(where: { $0.chemical == .muriaticAcid })
        #expect(acidAction != nil)
        #expect(acidAction!.amountOz > 0)
        #expect(acidAction!.urgency == .now) // pH > 8.0 is urgent-level
    }

    // MARK: - CYA interpolation

    @Test("CYA interpolation between table entries")
    func cyaInterpolation() {
        // CYA 35 is between 30 (min=2, target=4) and 40 (min=3, target=5)
        let target = DosageEngine.interpolatedFCTarget(forCYA: 35)
        #expect(target.min == 2.5)
        #expect(target.target == 4.5)
        #expect(target.slam == 14.0) // (12 + 16) / 2
    }

    @Test("CYA at exact table entry returns exact values")
    func cyaExactMatch() {
        let target = DosageEngine.interpolatedFCTarget(forCYA: 50)
        #expect(target.min == 4.0)
        #expect(target.target == 6.0)
        #expect(target.slam == 20.0)
    }

    @Test("CYA below table minimum clamps to first entry")
    func cyaBelowMinimum() {
        let target = DosageEngine.interpolatedFCTarget(forCYA: 0)
        #expect(target.min == 1.0)
        #expect(target.target == 3.0)
    }

    @Test("CYA above table maximum clamps to last entry")
    func cyaAboveMaximum() {
        let target = DosageEngine.interpolatedFCTarget(forCYA: 150)
        #expect(target.min == 7.0)
        #expect(target.target == 9.0)
    }

    // MARK: - Green water is urgent

    @Test("Green water clarity produces urgent status")
    func greenWaterIsUrgent() {
        let pool = makePool()
        let reading = makeReading(pool: pool, fc: 5, ph: 7.4, ta: 100, cya: 40, waterClarity: .green)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        #expect(output.status == .urgent)
        #expect(output.summary.contains("green"))
    }

    // MARK: - Dosage amount calculation

    @Test("Liquid chlorine amount is correct for 10k gallon pool")
    func chlorineAmountCorrect() {
        let pool = makePool(volumeGallons: 10_000)
        // CYA 40: target FC = 5. Current FC = 0. Need to raise by 5 ppm.
        let reading = makeReading(pool: pool, fc: 0, ph: 7.4, ta: 100, cya: 40)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        let chlorineAction = output.actions.first(where: { $0.chemical == .liquidChlorine })
        #expect(chlorineAction != nil)
        // 5 ppm * 1.28 oz/ppm * 1.0 (volume factor) = 6.4 fl oz
        #expect(chlorineAction!.amountOz == 6.4)
    }

    @Test("Dosage scales with pool volume")
    func dosageScalesWithVolume() {
        let smallPool = makePool(volumeGallons: 10_000)
        let largePool = makePool(volumeGallons: 20_000)
        let readingSmall = makeReading(pool: smallPool, fc: 0, ph: 7.4, ta: 100, cya: 40)
        let readingLarge = makeReading(pool: largePool, fc: 0, ph: 7.4, ta: 100, cya: 40)

        let outputSmall = DosageEngine.calculate(pool: smallPool, reading: readingSmall)
        let outputLarge = DosageEngine.calculate(pool: largePool, reading: readingLarge)

        let ozSmall = outputSmall.actions.first(where: { $0.chemical == .liquidChlorine })!.amountOz
        let ozLarge = outputLarge.actions.first(where: { $0.chemical == .liquidChlorine })!.amountOz
        #expect(ozLarge == ozSmall * 2)
    }

    // MARK: - Retest advice

    @Test("Urgent status gives short retest window")
    func urgentRetestAdvice() {
        let pool = makePool()
        let reading = makeReading(pool: pool, fc: 0, ph: 7.4, ta: 100, cya: 40)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        #expect(output.retestAdvice.contains("1-2 hours"))
    }

    @Test("Good status gives longer retest window")
    func goodRetestAdvice() {
        let pool = makePool()
        let reading = makeReading(pool: pool, fc: 5, ph: 7.4, ta: 100, cya: 40)
        let output = DosageEngine.calculate(pool: pool, reading: reading)

        #expect(output.retestAdvice.contains("2-3 days"))
    }
}
