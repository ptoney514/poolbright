import Testing
@testable import PoolBright

@Suite("StatusCalculator Tests")
struct StatusCalculatorTests {

    // MARK: - Helper

    private let defaultTarget = DosageEngine.FCTarget(min: 3, target: 5, slam: 16) // CYA 40

    // MARK: - Good status

    @Test("All readings in range returns good")
    func allGood() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.4, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .good)
    }

    @Test("Nil readings with no issues returns good")
    func nilReadingsGood() {
        let status = StatusCalculator.status(
            fc: nil, ph: nil, ta: nil,
            fcTarget: defaultTarget,
            waterClarity: nil
        )
        #expect(status == .good)
    }

    // MARK: - Attention status

    @Test("FC slightly below minimum is attention")
    func fcSlightlyLow() {
        let status = StatusCalculator.status(
            fc: 2, ph: 7.4, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .attention)
    }

    @Test("pH slightly high is attention")
    func phSlightlyHigh() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.9, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .attention)
    }

    @Test("pH slightly low is attention")
    func phSlightlyLow() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.1, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .attention)
    }

    @Test("Hazy water is attention")
    func hazyWater() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.4, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .hazy
        )
        #expect(status == .attention)
    }

    @Test("Cloudy water is attention")
    func cloudyWater() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.4, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .cloudy
        )
        #expect(status == .attention)
    }

    // MARK: - Urgent status

    @Test("FC of 0 is urgent")
    func fcZeroUrgent() {
        let status = StatusCalculator.status(
            fc: 0, ph: 7.4, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .urgent)
    }

    @Test("pH below 7.0 is urgent")
    func phVeryLow() {
        let status = StatusCalculator.status(
            fc: 5, ph: 6.8, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .urgent)
    }

    @Test("pH above 8.0 is urgent")
    func phVeryHigh() {
        let status = StatusCalculator.status(
            fc: 5, ph: 8.2, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .urgent)
    }

    @Test("Green water is urgent")
    func greenWaterUrgent() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.4, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .green
        )
        #expect(status == .urgent)
    }

    @Test("Green water overrides otherwise good readings")
    func greenOverridesGood() {
        let status = StatusCalculator.status(
            fc: 5, ph: 7.5, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .green
        )
        #expect(status == .urgent)
    }

    // MARK: - Urgency priority

    @Test("Urgent takes priority over attention")
    func urgentOverridesAttention() {
        // FC=0 (urgent) + pH slightly off (attention)
        let status = StatusCalculator.status(
            fc: 0, ph: 7.9, ta: 100,
            fcTarget: defaultTarget,
            waterClarity: .clear
        )
        #expect(status == .urgent)
    }
}
