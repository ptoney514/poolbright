import SwiftUI
import SwiftData

struct HomeView: View {
    @Bindable var appState: AppState
    @Binding var homePath: NavigationPath
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = HomeViewModel()
    @State private var weatherManager = WeatherStateManager()
    @State private var appeared = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let tabBarClearance: CGFloat = 86

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: 0) {
                    meshGradientHeader

                    VStack(spacing: Theme.Spacing.lg) {
                        ReadinessGaugeView(
                            score: viewModel.readinessScore,
                            lastScore: viewModel.lastScore,
                            streakResult: viewModel.streakResult
                        )
                        .staggeredAppear(index: 0, appeared: appeared)

                        ChemicalSummaryView(
                            pool: viewModel.pool,
                            onChemicalTap: { chemType in
                                homePath.append(HomeRoute.chemicalDetail(chemType))
                            }
                        )
                        .staggeredAppear(index: 1, appeared: appeared)

                        WeatherStripView(weather: weatherManager.weatherSnapshot)
                            .staggeredAppear(index: 2, appeared: appeared)

                        ctaButton
                            .staggeredAppear(index: 3, appeared: appeared)
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .offset(y: -32)
                }
                .padding(.bottom, tabBarClearance + Theme.Spacing.lg)
            }
            .scrollIndicators(.hidden)
            .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        }
        .ignoresSafeArea(edges: .top)
        .task(id: appState.currentPool?.id) {
            viewModel.pool = appState.currentPool
            viewModel.computeStreak()
            weatherManager.refresh(
                for: appState.currentPool,
                currentPoolID: appState.currentPool?.id,
                in: modelContext
            )

            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
        }
    }

    // MARK: - Mesh Gradient Header

    private var meshGradientHeader: some View {
        ZStack(alignment: .bottomLeading) {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                    [0.0, 0.5], [0.5, 0.5], [1.0, 0.5],
                    [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                ],
                colors: [
                    Theme.Colors.midnight, Theme.Colors.midnight, Theme.Colors.blueDepth,
                    Theme.Colors.midnight, Theme.Colors.blueDepth, Theme.Colors.azure,
                    Theme.Colors.blueDepth, Theme.Colors.azure, Theme.Colors.accent
                ]
            )
            .frame(height: 200)
            .ignoresSafeArea(edges: .top)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(viewModel.poolName)
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(.white)

                Text(viewModel.lastTestedText)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(.white.opacity(0.82))
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .frame(height: 200)
    }

    // MARK: - CTA Button

    private var ctaButton: some View {
        GradientButtonView(title: "Test My Water") {
            appState.selectedTab = .test
        }
        .accessibilityLabel("Test My Water")
        .accessibilityHint("Opens the water testing flow")
    }

}

#Preview("Home") {
    let appState = AppState()

    return HomeView(appState: appState, homePath: .constant(NavigationPath()))
        .environment(appState)
        .modelContainer(
            for: [
                Pool.self,
                Reading.self,
                MutationRecord.self,
                ChemicalLog.self,
                PoolNote.self,
                TreatmentMission.self,
                TreatmentMissionEvent.self
            ],
            inMemory: true
        )
}
