import SwiftUI

/// Displays the DosageOutput results after calculation in the card-based test flow.
struct TestResultsCard: View {
    let output: DosageOutput?
    let isGenerating: Bool
    let onTestAgain: () -> Void
    let onRate: (Int) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedRating: Int?
    @State private var appeared = false
    @Environment(EntitlementManager.self) private var entitlementManager
    @State private var showingPaywall = false

    var body: some View {
        if isGenerating {
            generatingView
        } else if let output {
            resultsView(output)
        } else {
            emptyView
        }
    }

    // MARK: - Generating State

    private var generatingView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            ProgressView()
                .scaleEffect(1.5)
                .tint(Theme.Colors.poolTeal)

            Text("Crunching the numbers...")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            Text("Calculating your personalized dosage recommendations")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
        .accessibilityLabel("Generating results")
    }

    // MARK: - Results

    private func resultsView(_ output: DosageOutput) -> some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                // Hero status section
                VStack(spacing: Theme.Spacing.sm) {
                    StatusBadgeView(status: output.status, size: .large)
                        .staggeredAppear(index: 0, appeared: appeared)

                    Text(output.summary)
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                        .multilineTextAlignment(.center)
                        .staggeredAppear(index: 1, appeared: appeared)
                }
                .padding(.top, Theme.Spacing.xl)

                // What's good section
                if !output.whatIsGood.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text("Looking Good")
                            .font(Theme.Typography.headline)
                            .foregroundStyle(Theme.Colors.success)

                        ForEach(output.whatIsGood, id: \.self) { item in
                            HStack(spacing: Theme.Spacing.sm) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.body)
                                    .foregroundStyle(Theme.Colors.success)
                                Text(item)
                                    .font(Theme.Typography.body)
                                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.Spacing.md)
                    .adaptiveCardStyle(colorScheme)
                    .staggeredAppear(index: 2, appeared: appeared)
                }

                // Recommended actions section
                if !output.actions.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        Text("Recommended Actions")
                            .font(Theme.Typography.headline)
                            .foregroundStyle(Theme.Colors.poolTeal)

                        ForEach(output.actions) { action in
                            ResultsActionRow(action: action)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.Spacing.md)
                    .adaptiveCardStyle(colorScheme)
                    .staggeredAppear(index: 3, appeared: appeared)
                }

                // Retest advice
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.body)
                        .foregroundStyle(Theme.Colors.poolTeal)
                    Text(output.retestAdvice)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
                .staggeredAppear(index: 4, appeared: appeared)

                // Rating section
                VStack(spacing: Theme.Spacing.sm) {
                    Text("Was this helpful?")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    HStack(spacing: Theme.Spacing.sm) {
                        ForEach(1...5, id: \.self) { rating in
                            Button {
                                HapticManager.impact(.light)
                                selectedRating = rating
                                onRate(rating)
                            } label: {
                                Text("\(rating)")
                                    .font(Theme.Typography.headline)
                                    .foregroundStyle(
                                        selectedRating == rating
                                            ? .white
                                            : Theme.Colors.poolTeal
                                    )
                                    .frame(width: 44, height: 44)
                                    .background(
                                        selectedRating == rating
                                            ? AnyShapeStyle(Theme.Colors.ctaGradient)
                                            : AnyShapeStyle(Theme.Colors.poolTeal.opacity(0.1))
                                    )
                                    .clipShape(Circle())
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                selectedRating == rating
                                                    ? Color.clear
                                                    : Theme.Colors.poolTeal.opacity(0.25),
                                                lineWidth: 0.5
                                            )
                                    )
                            }
                            .accessibilityLabel("Rate \(rating) out of 5")
                            .accessibilityAddTraits(selectedRating == rating ? [.isSelected] : [])
                        }
                    }
                }
                .padding(Theme.Spacing.md)
                .adaptiveCardStyle(colorScheme)
                .staggeredAppear(index: 5, appeared: appeared)

                // Pro nudge (free users only)
                if entitlementManager.accessTier == .free {
                    Button {
                        showingPaywall = true
                    } label: {
                        HStack(spacing: Theme.Spacing.xs) {
                            Image(systemName: "sparkles")
                                .font(.caption)
                            Text("Unlock AI coaching & weather automation with Pro")
                                .font(Theme.Typography.caption)
                        }
                        .foregroundStyle(Theme.Colors.poolTeal)
                    }
                    .buttonStyle(.plain)
                    .staggeredAppear(index: 6, appeared: appeared)
                }

                // Test Again button
                GradientButtonView(title: "Test Again") {
                    HapticManager.impact(.medium)
                    onTestAgain()
                }
                .staggeredAppear(index: 7, appeared: appeared)
                .accessibilityIdentifier("test_again_button")

                // Bottom padding for tab bar clearance
                Color.clear.frame(height: Theme.Spacing.huge)
            }
            .padding(.horizontal, Theme.Spacing.xl)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme))
        .onAppear {
            withAnimation(Theme.Animations.smooth) {
                appeared = true
            }
        }
        .sheet(isPresented: $showingPaywall) {
            PremiumPaywallView(context: .homeAI)
        }
        .accessibilityIdentifier("test_results_card")
    }

    // MARK: - Empty State

    private var emptyView: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image(systemName: "testtube.2")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Text("Complete the test to see results")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
    }
}

// MARK: - Results Action Row

private struct ResultsActionRow: View {
    let action: DosageAction
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: action.chemical.icon)
                .font(.title3)
                .foregroundStyle(urgencyColor)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                HStack {
                    Text(action.chemical.label)
                        .font(Theme.Typography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    Spacer()

                    Text(action.urgency.label)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(urgencyColor)
                        .padding(.horizontal, Theme.Spacing.xs)
                        .padding(.vertical, Theme.Spacing.xxxs)
                        .background(urgencyColor.opacity(0.12))
                        .clipShape(Capsule())
                }

                Text(action.amountFriendly)
                    .font(Theme.Typography.monoSmall)
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text(action.reason)
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                if let safety = action.safetyNote {
                    HStack(spacing: Theme.Spacing.xxxs) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                        Text(safety)
                            .font(Theme.Typography.caption)
                    }
                    .foregroundStyle(Theme.Colors.warning)
                }
            }
        }
        .padding(Theme.Spacing.sm)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))
    }

    private var urgencyColor: Color {
        switch action.urgency {
        case .now: Theme.Colors.error
        case .soon: Theme.Colors.warning
        case .routine: Theme.Colors.poolTeal
        case .monitor: Theme.Colors.textSecondary
        }
    }
}
