import SwiftUI

/// Renders a single chat bubble in the guided test flow.
struct ChatBubbleView: View {
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
            if message.isUser { Spacer(minLength: Theme.Spacing.xxxl) }

            if !message.isUser {
                Image(systemName: "drop.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.Colors.poolTeal)
            }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: Theme.Spacing.xxs) {
                Text(message.text)
                    .font(Theme.Typography.body)
                    .foregroundStyle(message.isUser ? .white : Theme.Colors.textPrimary)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(
                        message.isUser
                            ? AnyShapeStyle(Theme.Colors.ctaGradient)
                            : AnyShapeStyle(Theme.Colors.card)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg))
                    .themed(shadow: Theme.Shadows.sm)

                if let output = message.dosageOutput {
                    RecommendationCardView(output: output)
                        .padding(.top, Theme.Spacing.xs)
                }
            }

            if !message.isUser { Spacer(minLength: Theme.Spacing.xxxl) }
        }
        .padding(.horizontal, Theme.Spacing.md)
    }
}
