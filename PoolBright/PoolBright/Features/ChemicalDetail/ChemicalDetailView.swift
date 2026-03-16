import SwiftUI
import SwiftData

/// Main container for the Chemical Detail screen.
/// Composes hero, action card, trend chart, stats, treatment log, and reading history.
struct ChemicalDetailView: View {
    let chemicalType: ChemicalType
    let pool: Pool
    let modelContext: ModelContext

    @State private var viewModel: ChemicalDetailViewModel?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.md) {
                if let viewModel {
                    // Hero
                    ChemicalDetailHeroView(
                        chemicalType: chemicalType,
                        currentValue: viewModel.currentValue,
                        evaluationLevel: viewModel.evaluation?.level,
                        statusText: viewModel.evaluation?.statusText ?? "No data",
                        targetRangeText: viewModel.targetRangeText
                    )

                    // Action / Status card
                    sectionHeader(viewModel.needsAction ? "Recommendation" : "Status")

                    ChemicalActionCardView(viewModel: viewModel)

                    // Trend chart
                    if !viewModel.chartData.isEmpty {
                        sectionHeader("Trend")

                        ChemicalTrendChartView(
                            data: viewModel.chartData,
                            idealRange: chemicalType.defaultIdealRange,
                            chemicalType: chemicalType
                        )

                        // Stats row
                        if let stats = viewModel.stats {
                            ChemicalStatsRowView(
                                average: stats.avg,
                                high: stats.high,
                                low: stats.low,
                                chemicalType: chemicalType
                            )
                        }
                    }

                    // Treatment log
                    if !viewModel.chemicalLogs.isEmpty {
                        TreatmentLogView(
                            chemicalLogs: viewModel.chemicalLogs,
                            readings: viewModel.chartData,
                            chemicalType: chemicalType
                        )
                    }

                    // Reading history
                    if !viewModel.chartData.isEmpty {
                        ReadingHistoryView(
                            readings: viewModel.chartData,
                            idealRange: chemicalType.defaultIdealRange,
                            chemicalType: chemicalType
                        )
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
        .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .medium))
                        Text(pool.name)
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(Theme.V7.blue)
                }
            }
        }
        .onAppear {
            setupViewModel()
        }
    }

    // MARK: - Helpers

    private func setupViewModel() {
        guard viewModel == nil else { return }

        let currentValue: Double? = {
            guard let reading = pool.latestReading else { return nil }
            switch chemicalType {
            case .fc: return reading.fc
            case .cc: return reading.cc
            case .ph: return reading.ph
            case .alk: return reading.ta
            case .cya: return reading.cya
            }
        }()

        let vm = ChemicalDetailViewModel(
            chemicalType: chemicalType,
            currentValue: currentValue,
            pool: pool,
            modelContext: modelContext
        )

        // Evaluate
        if let value = currentValue {
            let context = EvaluationContext(
                readings: [chemicalType: value],
                poolGallons: pool.volumeGallons
            )
            vm.evaluation = ChemicalEvaluationEngine.evaluate(
                type: chemicalType, value: value, context: context
            )
        }

        vm.loadHistory()
        viewModel = vm
    }

    private var displayRange: ClosedRange<Double> {
        switch chemicalType {
        case .fc: 0...10
        case .cc: 0...3
        case .ph: 6.5...8.5
        case .alk: 0...200
        case .cya: 0...100
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Theme.V7.textTertiary(colorScheme))
            .tracking(1.2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Theme.Spacing.sm)
    }
}
