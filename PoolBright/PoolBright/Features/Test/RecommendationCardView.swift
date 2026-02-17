import SwiftUI

/// Rich card that displays dosage recommendations from a DosageOutput.
struct RecommendationCardView: View {
    let output: DosageOutput

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            // Header with status
            HStack {
                StatusBadgeView(status: output.status)
                Spacer()
                Text("v\(output.engineVersion)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            // Summary
            Text(output.summary)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textPrimary)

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
                                .foregroundStyle(Theme.Colors.textSecondary)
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
                    .foregroundStyle(Theme.Colors.textSecondary)
                Text(output.retestAdvice)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg))
        .themed(shadow: Theme.Shadows.md)
    }
}

// MARK: - Action Row

private struct ActionRow: View {
    let action: DosageAction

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
                        .foregroundStyle(Theme.Colors.textPrimary)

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
                    .foregroundStyle(Theme.Colors.textSecondary)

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
        .background(Theme.Colors.background)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.sm))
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
