import SwiftUI
import SwiftData

/// Card-based swipeable test input flow.
/// Replaces the old chat bubble UI with full-page cards for each chemical reading.
struct TestChatView: View {
    @Bindable var vm: TestChatViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var showingAuthSheet = false

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            testProgressBar

            // Mission card (shown when an active SLAM mission exists)
            if vm.hasActiveMission {
                MissionCommandCard(vm: vm) {
                    showingAuthSheet = true
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.xs)
            }

            // Card pager
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    TestInputCard(
                        chemical: .fc,
                        value: $vm.fcInput,
                        presets: ["3.0", "5.0", "7.0"],
                        onNext: { vm.advanceFromFC() },
                        onSkip: { vm.skipFC() }
                    )
                    .containerRelativeFrame(.horizontal)
                    .id(0)

                    TestInputCard(
                        chemical: .ph,
                        value: $vm.phInput,
                        presets: ["7.2", "7.4", "7.6"],
                        onNext: { vm.advanceFromPH() },
                        onSkip: { vm.skipPH() }
                    )
                    .containerRelativeFrame(.horizontal)
                    .id(1)

                    TestInputCard(
                        chemical: .ta,
                        value: $vm.taInput,
                        presets: ["80", "100", "120"],
                        onNext: { vm.advanceFromTA() },
                        onSkip: { vm.skipTA() }
                    )
                    .containerRelativeFrame(.horizontal)
                    .id(2)

                    TestInputCard(
                        chemical: .cya,
                        value: $vm.cyaInput,
                        presets: ["30", "50", "70"],
                        onNext: { vm.advanceFromCYA() },
                        onSkip: { vm.skipCYA() }
                    )
                    .containerRelativeFrame(.horizontal)
                    .id(3)

                    ClarityInputCard(onSelect: { clarity in
                        vm.advanceFromClarity(selection: clarity)
                    })
                    .containerRelativeFrame(.horizontal)
                    .id(4)

                    TestResultsCard(
                        output: vm.currentDosageOutput,
                        isGenerating: vm.isGenerating,
                        onTestAgain: { vm.startCardFlow() },
                        onRate: { rating in vm.submitRating(rating) }
                    )
                    .containerRelativeFrame(.horizontal)
                    .id(5)
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $vm.currentPage)
            .scrollDisabled(true)
            .scrollIndicators(.hidden)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingAuthSheet) {
            SignInView(allowsGuestContinue: false)
        }
        .onChange(of: AuthManager.shared.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                showingAuthSheet = false
            }
        }
        .onAppear {
            if vm.currentPage == nil || vm.currentPage == 0 {
                vm.startCardFlow()
            }
        }
        .accessibilityIdentifier("test_chat_view")
    }

    // MARK: - Progress Bar

    private var testProgressBar: some View {
        let totalSteps = 5 // FC, pH, TA, CYA, Clarity (results page is not a "step")
        let currentStep = min(vm.currentPage ?? 0, totalSteps)
        let progress = Double(currentStep) / Double(totalSteps)

        return VStack(spacing: Theme.Spacing.xs) {
            HStack {
                Text("Test My Pool")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                Spacer()
                Text("\(currentStep)/\(totalSteps)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: Theme.Radii.xs)
                        .fill(Theme.Colors.poolTeal.opacity(0.15))
                        .frame(height: 4)

                    RoundedRectangle(cornerRadius: Theme.Radii.xs)
                        .fill(Theme.Colors.ctaGradient)
                        .frame(width: geo.size.width * progress, height: 4)
                        .animation(Theme.Animations.snappy, value: currentStep)
                }
            }
            .frame(height: 4)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.top, Theme.Spacing.sm)
        .padding(.bottom, Theme.Spacing.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Test progress: step \(currentStep) of \(totalSteps)")
    }
}

// MARK: - Mission Command Card

struct MissionCommandCard: View {
    @Bindable var vm: TestChatViewModel
    let onRequireAuth: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("Treatment Mission")
                        .font(Theme.Typography.caption)
                        .fontWeight(.semibold)
                        .textCase(.uppercase)
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.76))

                    Text(vm.missionHeaderText)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(.white)
                }

                Spacer()

                Text(vm.missionPhaseLabel)
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(.white.opacity(0.2), in: Capsule())
            }

            ProgressView(value: vm.missionProgress)
                .tint(.white)
                .scaleEffect(y: 1.25)

            Text(vm.missionCoachText)
                .font(Theme.Typography.footnote)
                .foregroundStyle(.white.opacity(0.9))

            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: "clock")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.86))
                Text("Next checkpoint: \(vm.missionNextCheckText)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.white.opacity(0.86))
            }

            if !vm.missionEvents.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    ForEach(vm.missionEvents.prefix(3), id: \.id) { event in
                        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
                            Image(systemName: icon(for: event.kind))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(width: 14)
                            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                                Text(event.title)
                                    .font(Theme.Typography.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white.opacity(0.92))
                                Text(event.createdAt.relativeDescription)
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(.white.opacity(0.72))
                            }
                        }
                    }
                }
                .padding(.top, Theme.Spacing.xxxs)
            }

            HStack(spacing: Theme.Spacing.xs) {
                missionActionButton(
                    title: "Log Dose",
                    systemImage: "drop.fill",
                    background: .white.opacity(0.18)
                ) {
                    vm.logMissionChemicalAdded()
                }

                missionActionButton(
                    title: "Retest Now",
                    systemImage: "testtube.2",
                    foreground: Theme.Colors.poolTeal
                ) {
                    vm.launchRetestFlowFromMission()
                }

                missionActionButton(
                    title: "Complete",
                    systemImage: "checkmark.seal.fill",
                    background: Theme.Colors.success.opacity(0.3)
                ) {
                    vm.completeMissionFromTest()
                }
            }

            if let shareURL = vm.readOnlyMissionShareURL {
                Divider()
                    .overlay(.white.opacity(0.28))

                HStack(spacing: Theme.Spacing.xs) {
                    if AuthManager.shared.isAuthenticated {
                        ShareLink(item: shareURL) {
                            Label("Share Status", systemImage: "square.and.arrow.up")
                                .font(Theme.Typography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.Colors.poolTeal)
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .frame(maxWidth: .infinity)
                                .background(.white, in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    } else {
                        missionActionButton(
                            title: "Sign In to Share",
                            systemImage: "person.badge.key.fill",
                            foreground: Theme.Colors.poolTeal
                        ) {
                            onRequireAuth()
                        }
                    }

                    missionActionButton(
                        title: "Preview Web",
                        systemImage: "safari.fill",
                        background: .white.opacity(0.2)
                    ) {
                        openURL(shareURL)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            LinearGradient(
                colors: [Theme.Colors.blueDepth.opacity(0.96), Theme.Colors.azure.opacity(0.95)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                .stroke(Theme.Colors.glassStroke.opacity(0.82), lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(colorScheme == .dark ? 0.5 : 0.28), radius: 12, x: 0, y: 6)
    }

    private func missionActionButton(
        title: String,
        systemImage: String,
        background: Color = .white,
        foreground: Color = .white,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            HapticManager.impact(.light)
            action()
        } label: {
            HStack(spacing: Theme.Spacing.xxxs) {
                Image(systemName: systemImage)
                    .font(.caption)
                Text(title)
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .frame(maxWidth: .infinity)
            .background(
                background,
                in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func icon(for kind: MissionEventKind) -> String {
        switch kind {
        case .missionStarted: "flag.fill"
        case .testLogged: "testtube.2"
        case .chemicalAdded: "drop.fill"
        case .note: "note.text"
        case .phaseAdvanced: "arrow.triangle.2.circlepath"
        case .missionCompleted: "checkmark.seal.fill"
        }
    }
}
