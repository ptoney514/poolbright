import SwiftUI

/// Canvas-drawn radial gauge showing readiness score with streak info
struct ReadinessGaugeView: View {
    let score: Int
    let lastScore: Int?
    let streakResult: StreakResult
    let testedCount: Int

    @State private var animatedScore: Double = 0
    @State private var shimmerPhase: Double = 0
    @Environment(\.colorScheme) private var colorScheme

    private let gaugeSize: CGFloat = 88
    private let arcWidth: CGFloat = 6
    private let startAngle: Double = 195   // 150-degree arc centered at bottom
    private let sweepAngle: Double = 150

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            gaugeCanvas
            gaugeInfo
        }
        .v7Card()
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                animatedScore = Double(score)
            }
            if score >= 75 {
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                    shimmerPhase = 1
                }
            }
        }
        .onChange(of: score) { _, newValue in
            withAnimation(.easeOut(duration: 0.6)) {
                animatedScore = Double(newValue)
            }
        }
    }

    // MARK: - Gauge Canvas

    private var gaugeCanvas: some View {
        ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) / 2 - arcWidth / 2

                // Track arc (dark gray base)
                drawArc(
                    in: &context,
                    center: center,
                    radius: radius,
                    from: startAngle,
                    sweep: sweepAngle,
                    color: Color.white.opacity(0.08),
                    lineWidth: arcWidth,
                    dash: []
                )

                // Ghost arc (last score position)
                if let lastScore {
                    let ghostSweep = sweepAngle * Double(lastScore) / 100.0
                    drawArc(
                        in: &context,
                        center: center,
                        radius: radius,
                        from: startAngle,
                        sweep: ghostSweep,
                        color: Theme.V7.green.opacity(0.15),
                        lineWidth: arcWidth,
                        dash: [4, 3]
                    )
                }

                // Fill arc (animated score)
                let fillSweep = sweepAngle * animatedScore / 100.0
                if fillSweep > 0 {
                    drawArc(
                        in: &context,
                        center: center,
                        radius: radius,
                        from: startAngle,
                        sweep: fillSweep,
                        color: arcColor,
                        lineWidth: arcWidth,
                        dash: []
                    )
                }
            }
            .frame(width: gaugeSize, height: gaugeSize)

            // Center text
            VStack(spacing: 0) {
                Text("\(score)")
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.V7.textPrimary(colorScheme))

                Text("READINESS")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))
            }

            // Water shimmer overlay when score >= 75
            if score >= 75 {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Theme.V7.green.opacity(0.12 * shimmerPhase),
                                Color.clear
                            ],
                            center: UnitPoint(
                                x: 0.5 + 0.15 * cos(shimmerPhase * .pi * 2),
                                y: 0.5 + 0.15 * sin(shimmerPhase * .pi * 2)
                            ),
                            startRadius: 0,
                            endRadius: gaugeSize / 2
                        )
                    )
                    .frame(width: gaugeSize, height: gaugeSize)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: gaugeSize, height: gaugeSize)
    }

    // MARK: - Gauge Info (right side)

    private var gaugeInfo: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            // Last score badge
            if let lastScore {
                HStack(spacing: 6) {
                    Text("\(lastScore)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.V7.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Theme.V7.green.opacity(0.15))
                        .clipShape(Capsule())

                    Text("last")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                }
            }

            // Streak dots
            if !streakResult.dots.isEmpty {
                HStack(spacing: 4) {
                    ForEach(streakResult.dots) { dot in
                        Circle()
                            .fill(dotColor(for: dot.state))
                            .frame(width: 6, height: 6)
                            .overlay(
                                Circle()
                                    .stroke(dotBorderColor(for: dot.state), lineWidth: dot.state == .empty ? 0.5 : 0)
                            )
                    }

                    if streakResult.currentStreak > 0 {
                        Text("\(streakResult.currentStreak)wk")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                            .padding(.leading, 2)
                    }
                }
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 3)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(progressBarColor)
                        .frame(width: geo.size.width * progressFraction, height: 3)
                }
            }
            .frame(height: 3)

            // Tested count label
            Text("Tested \(testedCount) of 5")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
        }
    }

    // MARK: - Drawing

    private func drawArc(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        from startDeg: Double,
        sweep sweepDeg: Double,
        color: Color,
        lineWidth: CGFloat,
        dash: [CGFloat]
    ) {
        var path = Path()
        path.addArc(
            center: center,
            radius: radius,
            startAngle: .degrees(startDeg),
            endAngle: .degrees(startDeg + sweepDeg),
            clockwise: false
        )
        var style = StrokeStyle(lineWidth: lineWidth, lineCap: .round)
        if !dash.isEmpty {
            style.dash = dash
        }
        context.stroke(path, with: .color(color), style: style)
    }

    // MARK: - Computed Properties

    private var arcColor: Color {
        switch score {
        case 75...100: Theme.V7.green
        case 45..<75: Theme.V7.amber
        default: Theme.V7.red
        }
    }

    private var progressBarColor: Color {
        switch testedCount {
        case 4...5: Theme.V7.green
        case 2...3: Theme.V7.amber
        default: Theme.V7.red
        }
    }

    private var progressFraction: CGFloat {
        min(CGFloat(testedCount) / 5.0, 1.0)
    }

    private func dotColor(for state: StreakDotState) -> Color {
        switch state {
        case .full: Theme.V7.green
        case .partial: Theme.V7.amber
        case .empty: Color.clear
        }
    }

    private func dotBorderColor(for state: StreakDotState) -> Color {
        switch state {
        case .empty: Theme.V7.textTertiary(colorScheme)
        default: Color.clear
        }
    }
}
