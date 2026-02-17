import SwiftUI
import SwiftData

struct HomeView: View {
    @Bindable var appState: AppState
    @State private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    headerCard
                    statusSection
                    if viewModel.hasReadings {
                        chemistryGrid
                        actionsSection
                    } else {
                        emptyStateSection
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("PoolBright")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.poolTeal)
                }
            }
            .onChange(of: appState.currentPool) { _, newPool in
                viewModel.pool = newPool
            }
            .onAppear {
                viewModel.pool = appState.currentPool
            }
        }
    }

    // MARK: - Header Card

    private var headerCard: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(viewModel.poolName)
                        .font(Theme.Typography.title2)
                        .foregroundStyle(.white)

                    Text(viewModel.volumeFormatted)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                }

                Spacer()

                StatusBadgeView(status: viewModel.poolStatus)
            }

            HStack {
                Label(viewModel.sanitizerLabel, systemImage: "drop.fill")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(.white.opacity(0.8))

                Spacer()

                Label(viewModel.lastTestedText, systemImage: "clock")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.headerGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl))
        .themed(shadow: Theme.Shadows.md)
    }

    // MARK: - Status Section

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Status")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            Text(viewModel.statusSummary)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textSecondary)

            if !viewModel.whatIsGood.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    ForEach(viewModel.whatIsGood, id: \.self) { item in
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.Colors.success)
                                .font(Theme.Typography.footnote)
                            Text(item)
                                .font(Theme.Typography.subheadline)
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Chemistry Grid

    private var chemistryGrid: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Latest Readings")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible()),
            ], spacing: Theme.Spacing.sm) {
                ChemicalValueCell(label: "FC", value: viewModel.fcValue, unit: "ppm")
                ChemicalValueCell(label: "pH", value: viewModel.phValue, unit: "")
                ChemicalValueCell(label: "TA", value: viewModel.taValue, unit: "ppm")
                ChemicalValueCell(label: "CYA", value: viewModel.cyaValue, unit: "ppm")
                ChemicalValueCell(label: "CH", value: viewModel.chValue, unit: "ppm")
                if viewModel.pool?.sanitizer == .salt {
                    ChemicalValueCell(label: "Salt", value: viewModel.saltValue, unit: "ppm")
                }
            }
        }
        .padding(Theme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Actions Section

    private var actionsSection: some View {
        Group {
            if !viewModel.pendingActions.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Recommended Actions")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    ForEach(viewModel.pendingActions) { action in
                        actionRow(action)
                    }
                }
                .padding(Theme.Spacing.md)
                .cardStyle()
            }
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
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(action.amountFriendly)
                    .font(Theme.Typography.monoSmall)
                    .foregroundStyle(Theme.Colors.accent)

                Text(action.reason)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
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
