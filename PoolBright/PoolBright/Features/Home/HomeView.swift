import SwiftUI
import SwiftData

struct HomeView: View {
    @Bindable var appState: AppState
    @State private var viewModel = HomeViewModel()
    @State private var appeared = false
    @Environment(\.colorScheme) private var colorScheme

    private let tabBarClearance: CGFloat = 64
    private let floatingCTAHeight: CGFloat = 56

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: 0) {
                    // Gradient header with curved bottom
                    gradientHeader

                    // Content below the header -- overlaps the curve
                    VStack(spacing: Theme.Spacing.lg) {
                        // Glass pool status card (overlaps header)
                        poolStatusCard
                            .staggeredAppear(index: 0, appeared: appeared)

                        if viewModel.hasReadings {
                            chemistryMiniCards
                                .staggeredAppear(index: 1, appeared: appeared)

                            aiInsightCard
                                .staggeredAppear(index: 2, appeared: appeared)

                            actionsSection
                                .staggeredAppear(index: 3, appeared: appeared)
                        } else {
                            emptyStateSection
                                .staggeredAppear(index: 1, appeared: appeared)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .offset(y: -44) // Overlap onto the curved header
                }
                .padding(.bottom, viewModel.hasReadings ? floatingCTAHeight + tabBarClearance + Theme.Spacing.lg : Theme.Spacing.xl)
            }
            .scrollIndicators(.hidden)
            .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())

            // Floating "Test My Water" CTA
            if viewModel.pool != nil && viewModel.hasReadings {
                floatingCTA
                    .staggeredAppear(index: 4, appeared: appeared)
            }
        }
        .ignoresSafeArea(edges: .top)
        .onChange(of: appState.currentPool) { _, newPool in
            viewModel.pool = newPool
        }
        .onAppear {
            viewModel.pool = appState.currentPool
            withAnimation(Theme.Animations.smooth) {
                appeared = true
            }
        }
    }

    // MARK: - Gradient Header

    private var gradientHeader: some View {
        ZStack(alignment: .bottomLeading) {
            CurvedBottomShape(curveDepth: 36)
                .fill(Theme.Colors.headerGradient)
                .frame(height: 260)

            // Pool name and status in header
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("PoolBright")
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))

                Text(viewModel.poolName)
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(.white)

                HStack(spacing: Theme.Spacing.md) {
                    Label(viewModel.sanitizerLabel, systemImage: "drop.fill")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(.white.opacity(0.8))

                    Label(viewModel.lastTestedText, systemImage: "clock")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.bottom, 64)
        }
    }

    // MARK: - Pool Status Card (Glassmorphism)

    private var poolStatusCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text("Pool Status")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    Text(viewModel.statusSummary)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                }

                Spacer()

                StatusBadgeView(status: viewModel.poolStatus)
            }

            if !viewModel.whatIsGood.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    ForEach(viewModel.whatIsGood, id: \.self) { item in
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.Colors.success)
                                .font(.caption)
                            Text(item)
                                .font(Theme.Typography.footnote)
                                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        }
                    }
                }
            }
        }
        .padding(Theme.Spacing.lg)
        .glassCard()
    }

    // MARK: - 4-Column Chemistry Mini-Cards

    private var chemistryMiniCards: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Latest Readings")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.xs), count: 4), spacing: Theme.Spacing.xs) {
                ChemMiniCard(
                    label: "FC",
                    value: viewModel.fcValue,
                    status: chemStatus(for: viewModel.latestReading?.fc, metric: .fc),
                    colorScheme: colorScheme
                )
                ChemMiniCard(
                    label: "pH",
                    value: viewModel.phValue,
                    status: chemStatus(for: viewModel.latestReading?.ph, metric: .ph),
                    colorScheme: colorScheme
                )
                ChemMiniCard(
                    label: "TA",
                    value: viewModel.taValue,
                    status: chemStatus(for: viewModel.latestReading?.ta, metric: .ta),
                    colorScheme: colorScheme
                )
                ChemMiniCard(
                    label: "CYA",
                    value: viewModel.cyaValue,
                    status: chemStatus(for: viewModel.latestReading?.cya, metric: .cya),
                    colorScheme: colorScheme
                )
            }
        }
    }

    private func chemStatus(for value: Double?, metric: ChartMetric) -> ChemStatus {
        guard let value, let range = metric.idealRange else { return .unknown }
        if range.contains(value) { return .good }
        let lower = range.lowerBound
        let upper = range.upperBound
        let margin = (upper - lower) * 0.5
        if value >= lower - margin && value <= upper + margin { return .warning }
        return .critical
    }

    // MARK: - AI Insight Card

    private var aiInsightCard: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: "sparkles")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))

            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text("AI Insight")
                    .font(Theme.Typography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.8))

                Text(viewModel.statusSummary)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.aiGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
        .themed(shadow: Theme.Shadows.md)
    }

    // MARK: - Actions Section

    @ViewBuilder
    private var actionsSection: some View {
        if !viewModel.pendingActions.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Recommended Actions")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                ForEach(viewModel.pendingActions) { action in
                    actionRow(action)
                }
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)
        }
    }

    private func actionRow(_ action: DosageAction) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: action.chemical.icon)
                .font(.system(size: 20))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(action.chemical.label)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                Text(action.amountFriendly)
                    .font(Theme.Typography.monoSmall)
                    .foregroundStyle(Theme.Colors.accent)

                Text(action.reason)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }

            Spacer()

            Text(action.urgency.label)
                .font(Theme.Typography.caption)
                .foregroundStyle(urgencyColor(action.urgency))
                .padding(.horizontal, Theme.Spacing.xs)
                .padding(.vertical, Theme.Spacing.xxs)
                .background(urgencyColor(action.urgency).opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    private func urgencyColor(_ urgency: DosageAction.Urgency) -> Color {
        switch urgency {
        case .now: Theme.Colors.error
        case .soon: Theme.Colors.warning
        case .routine: Theme.Colors.poolTeal
        case .monitor: Theme.Colors.textSecondary
        }
    }

    // MARK: - Floating CTA

    private var floatingCTA: some View {
        Button {
            appState.selectedTab = .test
        } label: {
            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: "testtube.2")
                    .font(.system(size: 16, weight: .semibold))
                Text("Test My Water")
                    .font(Theme.Typography.headline)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.md)
            .background(Theme.Colors.ctaGradient)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
            .themed(shadow: Theme.Shadows.tealGlow)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, tabBarClearance)
    }

    // MARK: - Empty State

    private var emptyStateSection: some View {
        EmptyStateView(
            title: "No Tests Yet",
            subtitle: "Test your pool water to get personalized chemical dosage recommendations.",
            systemImage: "testtube.2",
            actionTitle: "Test My Water"
        ) {
            appState.selectedTab = .test
        }
        .padding(.top, Theme.Spacing.lg)
    }
}

// MARK: - Chemistry Mini Card

enum ChemStatus {
    case good, warning, critical, unknown

    var color: Color {
        switch self {
        case .good: Theme.Colors.success
        case .warning: Theme.Colors.warning
        case .critical: Theme.Colors.error
        case .unknown: Theme.Colors.textSecondary
        }
    }
}

private struct ChemMiniCard: View {
    let label: String
    let value: String
    let status: ChemStatus
    let colorScheme: ColorScheme

    var body: some View {
        VStack(spacing: Theme.Spacing.xxs) {
            Text(label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Text(value)
                .font(Theme.Typography.monoMedium)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            RoundedRectangle(cornerRadius: Theme.Radii.xs)
                .fill(status.color)
                .frame(height: 3)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.xs)
        .background(Theme.Colors.adaptiveCard(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
        .shadow(color: Theme.Colors.tealShadow, radius: 4, y: 2)
    }
}
