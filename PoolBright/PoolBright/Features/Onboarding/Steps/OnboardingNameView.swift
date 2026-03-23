import SwiftUI

struct OnboardingNameView: View {
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "pencil.circle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text("Name Your Pool")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Give it a name you'll recognize, like \"Backyard Pool\" or \"Main Pool\".")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                TextField("Pool name", text: $viewModel.poolName)
                    .font(Theme.Typography.title3)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.card)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                    .themed(shadow: Theme.Shadows.sm)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .accessibilityIdentifier("onboarding_pool_name_input")
                    .accessibilityLabel("Pool name")
                    .accessibilityHint("Enter a name you will recognize later.")

                if let error = viewModel.nameError {
                    Text(error)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.error)
                        .padding(.leading, Theme.Spacing.xs)
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .onAppear { isFocused = true }
    }
}
