import SwiftUI

struct OnboardingLocationView: View {
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var zipFocused: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "location.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text("Your Location")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Optional. Add location now for weather-aware guidance, or skip and set it later.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: Theme.Spacing.md) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Zip Code (optional)")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Colors.textSecondary)

                    TextField("e.g. 90210", text: $viewModel.locationZip)
                        .font(Theme.Typography.title3)
                        .keyboardType(.numberPad)
                        .padding(Theme.Spacing.md)
                        .background(Theme.Colors.card)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                        .themed(shadow: Theme.Shadows.sm)
                        .focused($zipFocused)
                        .accessibilityLabel("Zip code")
                        .accessibilityHint("Optional. Enter a five-digit zip code for weather-aware guidance.")

                    if let error = viewModel.locationError {
                        Text(error)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.error)
                            .padding(.leading, Theme.Spacing.xs)
                    } else {
                        Text("Leave blank to skip weather setup for now.")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .padding(.leading, Theme.Spacing.xs)
                    }

                    if let info = viewModel.locationInfoMessage {
                        Text(info)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.poolTeal)
                            .padding(.leading, Theme.Spacing.xs)
                    }
                }

                HStack(spacing: Theme.Spacing.md) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("City")
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Colors.textSecondary)

                        TextField("City", text: $viewModel.locationCity)
                            .font(Theme.Typography.body)
                            .padding(Theme.Spacing.md)
                            .background(Theme.Colors.card)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                            .themed(shadow: Theme.Shadows.sm)
                            .accessibilityLabel("City")
                            .accessibilityHint("Optional. Enter your city.")
                    }

                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("State")
                            .font(Theme.Typography.footnote)
                            .foregroundStyle(Theme.Colors.textSecondary)

                        TextField("ST", text: $viewModel.locationState)
                            .font(Theme.Typography.body)
                            .textInputAutocapitalization(.characters)
                            .padding(Theme.Spacing.md)
                            .background(Theme.Colors.card)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                            .themed(shadow: Theme.Shadows.sm)
                            .frame(width: 80)
                            .accessibilityLabel("State")
                            .accessibilityHint("Optional. Enter two-letter state abbreviation.")
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .onAppear { zipFocused = true }
    }
}
