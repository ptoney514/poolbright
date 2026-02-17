import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
    @Environment(\.colorScheme) private var colorScheme

    init(
        icon: String = "tray",
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    /// Convenience initializer using `subtitle` and `systemImage` parameter names.
    init(
        title: String,
        subtitle: String,
        systemImage: String = "tray",
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = systemImage
        self.title = title
        self.message = subtitle
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.poolTeal.opacity(0.5))

            VStack(spacing: Theme.Spacing.xs) {
                Text(title)
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                Text(message)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xxl)
            }

            if let actionTitle, let action {
                GradientButtonView(title: actionTitle, fullWidth: false, action: action)
                    .padding(.top, Theme.Spacing.sm)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
    }
}

#Preview {
    EmptyStateView(
        icon: "drop.triangle.fill",
        title: "No Readings Yet",
        message: "Test your pool water to see results here.",
        actionTitle: "Test Now"
    ) {}
}
