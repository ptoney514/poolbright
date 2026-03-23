import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: currentStep)

            // Navigation buttons
            HStack(spacing: Theme.Spacing.md) {
                if currentStep > 0 {
                    Button {
                        if reduceMotion {
                            currentStep -= 1
                        } else {
                            withAnimation {
                                currentStep -= 1
                            }
                        }
                    } label: {
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                    }
                    .accessibilityLabel("Back")
                    .accessibilityHint("Returns to the previous onboarding step.")
                }

                Spacer()

                if currentStep < totalSteps - 1 {
                    GradientButtonView(title: "Next", fullWidth: false) {
                        if viewModel.canAdvance(from: currentStep) {
                            let completedStep = currentStep
                            if reduceMotion {
                                currentStep += 1
                            } else {
                                withAnimation {
                                    currentStep += 1
                                }
                            }
                            ObservabilityService.shared.track(
                                AnalyticsEvent.onboardingStepCompleted,
                                properties: ["step_index": String(completedStep)]
                            )
                        }
                    }
                    .accessibilityIdentifier("onboarding_next")
                    .accessibilityLabel("Next")
                    .accessibilityHint("Moves to the next onboarding step.")
                } else {
                    GradientButtonView(title: isFinishing ? "Setting Up..." : "Get Started", fullWidth: false) {
                        if viewModel.canAdvance(from: currentStep) {
                            finishOnboarding()
                        }
                    }
                    .disabled(isFinishing)
                    .accessibilityIdentifier("onboarding_get_started")
                    .accessibilityLabel(isFinishing ? "Setting up account" : "Get started")
                    .accessibilityHint("Completes onboarding and creates your pool profile.")
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .onAppear {
            ObservabilityService.shared.track(AnalyticsEvent.onboardingStarted)
        }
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
                ObservabilityService.shared.track(
                    AnalyticsEvent.onboardingCompleted,
                    properties: [
                        "pool_type": pool.poolType,
                        "has_location": (pool.locationLat != nil && pool.locationLon != nil) ? "true" : "false"
                    ]
                )

                // Queue backend sync for Pro accounts; sync manager flushes immediately when online.
                if AuthManager.shared.isAuthenticated,
                   EntitlementManager.shared.hasAccess(to: .cloudSync) {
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
                    let payload = CreatePoolSyncPayload(localPoolId: pool.id, request: request)
                    SyncManager.shared.queueMutation(
                        entityType: "pool",
                        entityId: pool.id,
                        operation: "create",
                        payload: payload,
                        modelContext: modelContext
                    )
                }
            } catch {
                ObservabilityService.shared.capture(
                    error: error,
                    context: ["scope": "onboarding_finish"]
                )
                modelContext.delete(pool)
            }
            isFinishing = false
        }
    }
}
