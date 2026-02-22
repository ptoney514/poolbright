import SwiftUI

struct OnboardingPoolTypeView: View {
    @Bindable var viewModel: OnboardingViewModel

    private let poolTypes: [(value: String, label: String, icon: String, description: String)] = [
        ("inground", "In-Ground", "square.dashed", "Built into the ground with a permanent structure"),
        ("aboveground", "Above-Ground", "square.on.square", "Free-standing pool set on the ground surface"),
        ("spa", "Hot Tub / Spa", "drop.circle", "Smaller, heated body of water with separate dosing needs"),
    ]

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "house.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text("Pool Type")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("What type of pool do you have?")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            VStack(spacing: Theme.Spacing.md) {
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
            .padding(.horizontal, Theme.Spacing.xl)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.md)
    }
}
