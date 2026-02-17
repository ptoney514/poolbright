import SwiftUI

struct OnboardingSurfaceView: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: Theme.Spacing.xxl) {
            Spacer()

            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "square.grid.3x3.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.poolTeal)

                Text("Surface Type")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("The surface material affects chemical balance targets.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: Theme.Spacing.md) {
                ForEach(SurfaceType.allCases, id: \.self) { surface in
                    OptionCardView(
                        icon: surface.icon,
                        title: surface.label,
                        subtitle: nil,
                        isSelected: viewModel.surfaceType == surface
                    ) {
                        viewModel.surfaceType = surface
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
