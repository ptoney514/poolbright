import SwiftUI

/// Container for per-chemical feedback cards, sorted by severity
struct IntelPanelView: View {
    let evaluations: [ChemicalType: EvaluationResult]
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Group {
            if evaluations.isEmpty {
                emptyState
            } else {
                populatedState
            }
        }
        .animation(Theme.Animations.smooth, value: evaluations.isEmpty)
    }

    // MARK: - States

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "drop.fill")
                .font(.system(size: 28))
                .foregroundStyle(Theme.V7.blue.opacity(0.4))

            Text("Enter a reading \u{2014} I\u{2019}ll analyze with today\u{2019}s conditions")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.xxl)
        .v7Card()
        .transition(.opacity)
    }

    private var populatedState: some View {
        VStack(spacing: Theme.V7.gridGap) {
            ForEach(sortedEvaluations, id: \.chemicalType) { evaluation in
                IntelCardView(evaluation: evaluation)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .top)),
                        removal: .opacity
                    ))
            }
        }
    }

    // MARK: - Sorting

    /// Sort evaluations by severity: crit first, then warn, then ok
    private var sortedEvaluations: [EvaluationResult] {
        evaluations.values.sorted { lhs, rhs in
            severityOrder(lhs.level) < severityOrder(rhs.level)
        }
    }

    private func severityOrder(_ level: EvaluationLevel) -> Int {
        switch level {
        case .crit: 0
        case .warn: 1
        case .ok: 2
        }
    }
}
