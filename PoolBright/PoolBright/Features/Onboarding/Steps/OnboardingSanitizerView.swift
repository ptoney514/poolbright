import SwiftUI

struct OnboardingSanitizerView: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "drop.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text("Sanitizer Type")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("How do you sanitize your pool?")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            VStack(spacing: Theme.Spacing.md) {
                ForEach(SanitizerType.allCases, id: \.self) { sanitizer in
                    OptionCardView(
                        icon: sanitizer.icon,
                        title: sanitizer.label,
                        subtitle: sanitizer.description,
                        isSelected: viewModel.sanitizerType == sanitizer
                    ) {
                        viewModel.sanitizerType = sanitizer
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.md)
    }
}
