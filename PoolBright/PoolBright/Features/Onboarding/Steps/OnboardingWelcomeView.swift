import SwiftUI

struct OnboardingWelcomeView: View {
    @Bindable var viewModel: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.lg) {
                heroCard
                    .staggeredAppear(index: 0, appeared: appeared)

                quickStartCard
                    .staggeredAppear(index: 1, appeared: appeared)

                noAccountCallout
                    .staggeredAppear(index: 2, appeared: appeared)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(Theme.Animations.smooth) {
                    appeared = true
                }
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("POOLBRIGHT")
                        .font(Theme.Typography.caption)
                        .fontWeight(.bold)
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.85))

                    Text("AI Pool Care,\nWithout Guesswork")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(.white)

                    Text("Track chemistry, anticipate weather impact, and run guided SLAM recovery in one flow.")
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }

                Spacer(minLength: 0)

                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
                    .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion && appeared)
            }

            HStack(spacing: Theme.Spacing.xs) {
                heroPill("Chemicals")
                heroPill("Weather")
                heroPill("SLAM Missions")
            }
        }
        .padding(Theme.Spacing.lg)
        .background(
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                    [0.0, 0.5], [0.5, 0.5], [1.0, 0.5],
                    [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                ],
                colors: [
                    Theme.Colors.midnight, Theme.Colors.midnight, Theme.Colors.blueDepth,
                    Theme.Colors.midnight, Theme.Colors.blueDepth, Theme.Colors.azure,
                    Theme.Colors.blueDepth, Theme.Colors.azure, Theme.Colors.accent
                ]
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xxl, style: .continuous)
                .stroke(Theme.Colors.glassStroke.opacity(0.85), lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(0.28), radius: 14, x: 0, y: 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("PoolBright introduction")
        .accessibilityValue("AI pool care without guesswork. Covers chemicals, weather, and SLAM missions.")
    }

    private func heroPill(_ title: String) -> some View {
        Text(title)
            .font(Theme.Typography.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .background(.white.opacity(0.16), in: Capsule())
    }

    private var quickStartCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("What happens first")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            actionRow(
                icon: "testtube.2",
                title: "Log your first test in under 30 seconds",
                subtitle: "Use values from any strip or drop kit."
            )
            actionRow(
                icon: "function",
                title: "Get exact dosage actions",
                subtitle: "PoolBright translates readings into clear next steps."
            )
            actionRow(
                icon: "sun.max.trianglebadge.exclamationmark.fill",
                title: "See weather-aware guidance",
                subtitle: "High UV, heat, or rain updates your chlorine strategy."
            )
            actionRow(
                icon: "scope",
                title: "Start a SLAM mission when recovery is urgent",
                subtitle: "Checkpoint-driven prompts keep treatment on track."
            )
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(.light)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Getting started steps")
    }

    private var noAccountCallout: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: "person.crop.circle.badge.checkmark")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 30, height: 30)
                .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text("Easy entry: start as guest")
                    .font(Theme.Typography.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("You can begin immediately and create an account when you're ready to sync and unlock Pro features.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.poolTeal.opacity(0.1), in: RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Guest mode available")
        .accessibilityValue("You can start now and create an account later for sync and pro features.")
    }

    private func actionRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 28, height: 28)
                .background(Theme.Colors.poolTeal.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))

            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(title)
                    .font(Theme.Typography.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(subtitle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            Spacer(minLength: 0)
        }
    }
}
