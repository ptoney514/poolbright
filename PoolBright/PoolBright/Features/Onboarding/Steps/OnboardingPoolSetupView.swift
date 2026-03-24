import SwiftUI

struct OnboardingPoolSetupView: View {
    @Bindable var viewModel: OnboardingViewModel
    @FocusState private var isNameFocused: Bool

    private let poolTypes: [(value: String, label: String, icon: String, description: String)] = [
        ("inground", "In-Ground", "square.dashed", "Built into the ground with a permanent structure"),
        ("aboveground", "Above-Ground", "square.on.square", "Free-standing pool set on the ground surface"),
        ("spa", "Hot Tub / Spa", "drop.circle", "Smaller, heated body of water with separate dosing needs"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                // Header
                VStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "pencil.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Theme.Colors.poolTeal)

                    Text("Set Up Your Pool")
                        .font(Theme.Typography.largeTitle)
                        .foregroundStyle(Theme.Colors.textPrimary)
                }
                .padding(.top, Theme.Spacing.md)

                // Pool name section
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Pool Name")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    TextField("e.g. Backyard Pool", text: $viewModel.poolName)
                        .font(Theme.Typography.title3)
                        .padding(Theme.Spacing.md)
                        .background(Theme.Colors.card)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
                        .themed(shadow: Theme.Shadows.sm)
                        .focused($isNameFocused)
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

                // Pool type section
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Pool Type")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    ForEach(poolTypes, id: \.value) { type in
                        OptionCardView(
                            icon: type.icon,
                            title: type.label,
                            subtitle: type.description,
                            isSelected: viewModel.poolType == type.value
                        ) {
                            viewModel.poolType = type.value
                        }
                    }
                }

                // Sanitizer section
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text("Sanitizer Type")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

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
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear { isNameFocused = true }
    }
}
