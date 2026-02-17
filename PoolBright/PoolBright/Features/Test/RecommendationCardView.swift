import SwiftUI

/// Rich card that displays dosage recommendations from a DosageOutput.
struct RecommendationCardView: View {
    let output: DosageOutput
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 0) {
            // Gradient accent strip on left
            RoundedRectangle(cornerRadius: 2)
                .fill(Theme.Colors.ctaGradient)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                // Header with status
                HStack {
                    StatusBadgeView(status: output.status)
                    Spacer()
                    Text("v\(output.engineVersion)")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }

                // Summary
                Text(output.summary)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                // What's good
                if !output.whatIsGood.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                        Text("Looking Good")
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Colors.success)
                        ForEach(output.whatIsGood, id: \.self) { item in
                            HStack(spacing: Theme.Spacing.xxs) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(Theme.Colors.success)
                                Text(item)
                                    .font(Theme.Typography.footnote)
                                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                            }
                        }
                    }
                }

                // Actions
                if !output.actions.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("Recommended Actions")
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Colors.poolTeal)

                        ForEach(output.actions) { action in
                            ActionRow(action: action)
                        }
                    }
                }

                // Retest advice
                HStack(spacing: Theme.Spacing.xxs) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    Text(output.retestAdvice)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
            .padding(Theme.Spacing.md)
        }
        .background(Theme.Colors.adaptiveCard(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
        .themed(shadow: Theme.Shadows.md)
    }
}

// MARK: - Action Row

private struct ActionRow: View {
    let action: DosageAction
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: action.chemical.icon)
                .font(.body)
                .foregroundStyle(urgencyColor)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                HStack {
                    Text(action.chemical.label)
                        .font(Theme.Typography.footnote)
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
                    .font(Theme.Typography.caption)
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
