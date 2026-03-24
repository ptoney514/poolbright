import SwiftUI

struct OnboardingVolumeView: View {
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var isFocused: Bool

    private var isSpa: Bool {
        viewModel.poolType == "spa"
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "ruler.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text(isSpa ? "Water Volume" : "Pool Volume")
                    .font(Theme.Typography.largeTitle)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("We use this to calculate exact chemical dosages. An estimate is fine to start.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack {
                    TextField(isSpa ? "e.g. 650" : "e.g. 15000", text: $viewModel.volumeText)
                        .font(Theme.Typography.title3)
                        .keyboardType(.numberPad)
                        .focused($isFocused)
                        .accessibilityIdentifier("onboarding_volume_input")
                        .accessibilityLabel(isSpa ? "Spa volume" : "Pool volume")
                        .accessibilityHint("Enter estimated water volume in gallons.")

                    Text("gallons")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .accessibilityHidden(true)
                }
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.card)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                .themed(shadow: Theme.Shadows.sm)

                if let error = viewModel.volumeError {
                    Text(error)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.error)
                        .padding(.leading, Theme.Spacing.xs)
                }

                Text(
                    isSpa
                        ? "Typical hot tub: 300 - 900 gallons"
                        : "Typical in-ground pool: 10,000 - 20,000 gallons"
                )
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .padding(.leading, Theme.Spacing.xs)
                    .padding(.top, Theme.Spacing.xxs)
            }
            .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .onAppear { isFocused = true }
    }
}
