import SwiftUI

/// Hero card showing pool readiness score with stability ring, matching Insights' stabilityHeroCard
struct ReadinessGaugeView: View {
    let score: Int
    let lastScore: Int?
    let streakResult: StreakResult
    var testedCount: Int = 0

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Theme.Spacing.lg) {
            readinessRing

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Water Stability")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)

                Text(consistencyLabel)
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(.white.opacity(0.82))

                if !streakResult.dots.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(streakResult.dots) { dot in
                            Circle()
                                .fill(dotColor(for: dot.state))
                                .frame(width: 6, height: 6)
                                .overlay(
                                    Circle()
                                        .stroke(
                                            dot.state == .empty ? Color.white.opacity(0.4) : Color.clear,
                                            lineWidth: 0.5
                                        )
                                )
                        }

                        if streakResult.currentStreak > 0 {
                            Text("\(streakResult.currentStreak)wk")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white.opacity(0.6))
                                .padding(.leading, 2)
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.headerGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous)
                .stroke(Theme.Colors.heroStroke, lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(0.35), radius: 18, x: 0, y: 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Water readiness")
        .accessibilityValue("\(score) out of 100. \(consistencyLabel)")
    }

    // MARK: - Readiness Ring

    private var readinessRing: some View {
        let progress = max(0.0, min(1.0, Double(score) / 100.0))

        return ZStack {
            Circle()
                .stroke(.white.opacity(0.18), lineWidth: 10)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Theme.Colors.accentGradient,
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : Theme.Animations.smooth, value: progress)

            VStack(spacing: 0) {
                Text("\(score)")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("score")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(width: 106, height: 106)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Readiness score")
        .accessibilityValue("\(score) out of 100")
    }

    // MARK: - Computed Properties

    private var consistencyLabel: String {
        switch score {
        case 80...100: "Excellent consistency. Keep it up!"
        case 60..<80: "Good balance. Minor adjustments may help."
        case 40..<60: "Moderate stability. Consider testing more often."
        case 1..<40: "Needs attention. A fresh test is recommended."
        default: "Test your water to establish a baseline."
        }
    }

    private func dotColor(for state: StreakDotState) -> Color {
        switch state {
        case .full: Theme.Colors.success
        case .partial: Theme.Colors.warning
        case .empty: Color.clear
        }
    }
}
