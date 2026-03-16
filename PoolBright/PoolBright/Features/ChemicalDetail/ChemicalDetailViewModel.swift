import SwiftUI
import SwiftData

@Observable
@MainActor
final class ChemicalDetailViewModel {
    let chemicalType: ChemicalType
    let currentValue: Double?
    let pool: Pool
    let modelContext: ModelContext

    // Target
    var adjustableTarget: Double
    private var targetMin: Double
    private var targetMax: Double
    private let targetStep: Double

    // Product selection
    var selectedProductIndex: Int = 0
    var products: [ChemicalProduct]

    // Evaluation
    var evaluation: EvaluationResult?
    var weatherSnapshot: WeatherSnapshot?

    // State
    var hasLogged = false
    var historicalReadings: [Reading] = []
    var chemicalLogs: [ChemicalLog] = []

    init(
        chemicalType: ChemicalType,
        currentValue: Double?,
        pool: Pool,
        modelContext: ModelContext,
        evaluation: EvaluationResult? = nil,
        weatherSnapshot: WeatherSnapshot? = nil
    ) {
        self.chemicalType = chemicalType
        self.currentValue = currentValue
        self.pool = pool
        self.modelContext = modelContext
        self.evaluation = evaluation
        self.weatherSnapshot = weatherSnapshot
        self.products = ProductCatalog.products(for: chemicalType)

        // Set target range based on chemical type
        let range = chemicalType.defaultIdealRange
        self.targetMin = range.lowerBound
        self.targetMax = range.upperBound
        self.adjustableTarget = (range.lowerBound + range.upperBound) / 2

        // Step size
        switch chemicalType {
        case .fc: self.targetStep = 0.5
        case .ph: self.targetStep = 0.1
        case .alk: self.targetStep = 5
        case .cya: self.targetStep = 5
        case .cc: self.targetStep = 0.1
        }

        // If we have a CYA-adjusted FC target, use it
        if chemicalType == .fc {
            let cya = pool.latestReading?.cya ?? 0
            let fcTarget = DosageEngine.interpolatedFCTarget(forCYA: cya)
            self.adjustableTarget = fcTarget.target
            self.targetMin = fcTarget.min
            self.targetMax = fcTarget.target * 1.5
        }
    }

    var selectedProduct: ChemicalProduct? {
        guard selectedProductIndex < products.count else { return nil }
        return products[selectedProductIndex]
    }

    var dosingResult: DosingResult? {
        guard let currentValue, let product = selectedProduct else { return nil }
        return DosingCalculator.calculate(
            current: currentValue,
            target: adjustableTarget,
            product: product,
            poolGallons: pool.volumeGallons,
            weather: weatherSnapshot
        )
    }

    var needsAction: Bool {
        guard let currentValue else { return true }
        return currentValue < targetMin || currentValue > targetMax
    }

    var targetRangeText: String {
        let range = chemicalType.defaultIdealRange
        if chemicalType == .ph {
            return "\(range.lowerBound.chemValue) – \(range.upperBound.chemValue)"
        }
        return "\(Int(range.lowerBound)) – \(Int(range.upperBound)) \(chemicalType.unit)"
    }

    // MARK: - Actions

    func adjustTarget(by delta: Double) {
        let newTarget = adjustableTarget + delta
        adjustableTarget = min(max(newTarget, targetMin), targetMax)
    }

    func selectProduct(at index: Int) {
        guard index < products.count else { return }
        selectedProductIndex = index
        hasLogged = false
    }

    func logAddition() {
        guard !hasLogged else { return }
        guard let product = selectedProduct, let dose = dosingResult, !dose.isWrongDirection, dose.amount > 0 else { return }

        let log = ChemicalLog(
            pool: pool,
            chemicalName: product.name,
            amount: dose.amount,
            unit: ChemicalDoseUnit(rawValue: dose.unit == "fl oz" ? "fl_oz" : dose.unit) ?? .oz
        )
        log.chemicalTypeRaw = chemicalType.rawValue
        log.productName = product.name
        log.sourceReadingId = pool.latestReading?.id

        modelContext.insert(log)
        try? modelContext.save()
        hasLogged = true
        HapticManager.notification(.success)
    }

    func loadHistory() {
        let readingRepo = ReadingRepository(modelContext: modelContext)
        historicalReadings = readingRepo.fetchForPool(pool, limit: 20)

        let logRepo = ChemicalLogRepository(modelContext: modelContext)
        chemicalLogs = logRepo.fetchByChemicalType(pool, type: chemicalType, limit: 10)
    }

    // MARK: - Chart Data Helpers

    func readingValue(for reading: Reading) -> Double? {
        switch chemicalType {
        case .fc: reading.fc
        case .cc: reading.cc
        case .ph: reading.ph
        case .alk: reading.ta
        case .cya: reading.cya
        }
    }

    var chartData: [(date: Date, value: Double)] {
        historicalReadings.compactMap { reading in
            guard let value = readingValue(for: reading) else { return nil }
            return (date: reading.createdAt, value: value)
        }.reversed() // chronological order
    }

    var stats: (avg: Double, high: Double, low: Double)? {
        let values = chartData.map(\.value)
        guard !values.isEmpty else { return nil }
        let avg = values.reduce(0, +) / Double(values.count)
        return (avg: avg, high: values.max()!, low: values.min()!)
    }
}
