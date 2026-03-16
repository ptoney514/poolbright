import SwiftUI

/// Per-chemical feedback card showing evaluation status, feedback text, tags, and optional dosing advice
struct IntelCardView: View {
    let evaluation: EvaluationResult
    @State private var appeared = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            // Header: chemical badge + status
            HStack(spacing: Theme.Spacing.xs) {
                chemicalBadge
                Spacer()
                statusLabel
            }

            // Body: feedback text
            Text(evaluation.feedback)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.V7.textSecondary(colorScheme))
                .fixedSize(horizontal: false, vertical: true)

            // Tags row
            if !evaluation.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(evaluation.tags) { tag in
                            FeedbackTagView(tag: tag)
                        }
                    }
                }
            }

            // Optional dosing block
            if let dosing = evaluation.dosingAdvice {
                dosingRow(dosing)
            }
        }
        .v7Card()
        .statusGlow(level: evaluation.level)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
        .onAppear {
            withAnimation(Theme.Animations.smooth) {
                appeared = true
            }
        }
    }

    // MARK: - Subviews

    private var chemicalBadge: some View {
        Text(evaluation.chemicalType.shortLabel)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(badgeColor)
            .clipShape(Capsule())
    }

    private var statusLabel: some View {
        HStack(spacing: 4) {
            Image(systemName: evaluation.statusIcon)
                .font(.system(size: 11, weight: .semibold))
            Text(evaluation.statusText)
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(statusColor)
    }

    private func dosingRow(_ dosing: String) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: "eyedropper.halffull")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.V7.blue)
            Text(dosing)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.V7.blue)
        }
        .padding(Theme.Spacing.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.V7.blue.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))
    }

    // MARK: - Colors

    private var badgeColor: Color {
        switch evaluation.level {
        case .ok: Theme.V7.green
        case .warn: Theme.V7.amber
        case .crit: Theme.V7.red
        }
    }

    private var statusColor: Color {
        switch evaluation.level {
        case .ok: Theme.V7.green
        case .warn: Theme.V7.amber
        case .crit: Theme.V7.red
        }
    }
}
