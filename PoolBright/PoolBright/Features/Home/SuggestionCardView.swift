import SwiftUI

/// Purple-tinted suggestion card showing a recommended next action
struct SuggestionCardView: View {
    let suggestion: SuggestionResult?
    let onDismiss: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let suggestion {
            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                // Header with lightbulb
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.V7.purple)

                    Text(suggestion.reason)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.V7.textPrimary(colorScheme))

                    Spacer()
                }

                // Explanation text
                Text(suggestion.explanation)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.V7.textSecondary(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)

                // Dismiss button
                HStack {
                    Spacer()
                    Button(action: onDismiss) {
                        Text("Not today")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.V7.purple.opacity(0.7))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Theme.V7.purple.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(Theme.Spacing.md)
            .background(Theme.V7.suggestionGradient)
            .clipShape(RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous)
                    .stroke(Theme.V7.purple.opacity(0.2), lineWidth: 0.5)
            )
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .scale(scale: 0.95)),
                removal: .opacity
            ))
        }
    }
}
