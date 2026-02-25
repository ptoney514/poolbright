import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var appState: AppState
    @State private var viewModel = OnboardingViewModel()
    @State private var currentStep = 0
    @State private var isFinishing = false

    private let totalSteps = 7

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            ProgressIndicatorView(current: currentStep, total: totalSteps)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.sm)

            // Step content
            TabView(selection: $currentStep) {
                OnboardingWelcomeView(viewModel: viewModel)
                    .tag(0)
                OnboardingNameView(viewModel: viewModel)
                    .tag(1)
                OnboardingPoolTypeView(viewModel: viewModel)
                    .tag(2)
                OnboardingSurfaceView(viewModel: viewModel)
                    .tag(3)
                OnboardingSanitizerView(viewModel: viewModel)
                    .tag(4)
                OnboardingVolumeView(viewModel: viewModel)
                    .tag(5)
                OnboardingLocationView(viewModel: viewModel)
                    .tag(6)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.3), value: currentStep)

            // Navigation buttons
            HStack(spacing: Theme.Spacing.md) {
                if currentStep > 0 {
                    Button {
                        withAnimation { currentStep -= 1 }
                    } label: {
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }

                Spacer()

                if currentStep < totalSteps - 1 {
                    GradientButtonView(title: "Next", fullWidth: false) {
                        if viewModel.canAdvance(from: currentStep) {
                            withAnimation { currentStep += 1 }
                        }
                    }
                } else {
                    GradientButtonView(title: isFinishing ? "Setting Up..." : "Get Started", fullWidth: false) {
                        if viewModel.canAdvance(from: currentStep) {
                            finishOnboarding()
                        }
                    }
                    .disabled(isFinishing)
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private func finishOnboarding() {
        guard !isFinishing else { return }
        isFinishing = true

        Task {
            let pool = await viewModel.createPool(in: modelContext)
            do {
                try modelContext.save()
                appState.currentPool = pool
                appState.hasCompletedOnboarding = true

                // Best-effort backend sync for Pro accounts only.
                if AuthManager.shared.isAuthenticated,
                   EntitlementManager.shared.hasAccess(to: .cloudSync) {
                    let poolId = pool.id
                    let request = CreatePoolRequest(
                        name: pool.name,
                        volumeGallons: pool.volumeGallons,
                        poolType: pool.poolType,
                        surfaceType: pool.surfaceType,
                        sanitizerType: pool.sanitizerType,
                        locationZip: pool.locationZip,
                        locationCity: pool.locationCity,
                        locationState: pool.locationState,
                        locationLat: pool.locationLat,
                        locationLon: pool.locationLon
                    )
                    Task.detached {
                        do {
                            let apiPool = try await APIClient.shared.createPool(request)
                            await MainActor.run { [modelContext] in
                                let descriptor = FetchDescriptor<Pool>(predicate: #Predicate { $0.id == poolId })
                                if let localPool = try? modelContext.fetch(descriptor).first {
                                    localPool.serverId = apiPool.id
                                    try? modelContext.save()
                                }
                            }
                        } catch {
                            print("[PoolBright] Backend pool sync failed: \(error.localizedDescription)")
                        }
                    }
                }
            } catch {
                modelContext.delete(pool)
            }
            isFinishing = false
        }
    }
}
