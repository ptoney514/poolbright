import SwiftUI

/// Renders a single chat bubble in the guided test flow.
struct ChatBubbleView: View {
    let message: ChatMessage
    @Environment(\.colorScheme) private var colorScheme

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
                    .foregroundStyle(message.isUser ? .white : Theme.Colors.adaptiveTextPrimary(colorScheme))
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(
                        message.isUser
                            ? AnyShapeStyle(Theme.Colors.ctaGradient)
                            : AnyShapeStyle(Theme.Colors.adaptiveCard(colorScheme))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(
                        color: message.isUser
                            ? Theme.Colors.tealShadow
                            : .black.opacity(0.06),
                        radius: message.isUser ? 8 : 4,
                        y: message.isUser ? 4 : 2
                    )

                if let output = message.dosageOutput {
                    RecommendationCardView(output: output)
                        .padding(.top, Theme.Spacing.xs)
                }
            }

            if !message.isUser { Spacer(minLength: Theme.Spacing.xxxl) }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(message.isUser ? "You" : "PoolBright")
        .accessibilityValue(message.text)
    }
}
