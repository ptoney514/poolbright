import SwiftUI

struct OnboardingWelcomeView: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            Image(systemName: "water.waves")
                .font(.system(size: 72))
                .foregroundStyle(Theme.Colors.ctaGradient)

            VStack(spacing: Theme.Spacing.sm) {
                Text("Welcome to PoolBright")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Crystal-clear water starts with smart chemistry. Let's set up your pool in just a few steps.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                featureRow(icon: "drop.fill", title: "Test Your Water", subtitle: "Enter readings from any test kit")
                featureRow(icon: "flask.fill", title: "Get Dosages", subtitle: "Precise chemical amounts for your pool")
                featureRow(icon: "chart.line.uptrend.xyaxis", title: "Track History", subtitle: "See trends over time")
            }
            .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private func featureRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(title)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(subtitle)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
        }
    }
}
