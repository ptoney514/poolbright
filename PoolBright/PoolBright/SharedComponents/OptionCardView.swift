import SwiftUI

struct OptionCardView: View {
    let icon: String
    let title: String
    var subtitle: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(isSelected ? Theme.Colors.poolTeal : Theme.Colors.textSecondary)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text(title)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    if let subtitle {
                        Text(subtitle)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.Colors.poolTeal)
                        .font(.title3)
                }
            }
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radii.lg)
                    .stroke(isSelected ? Theme.Colors.poolTeal : Color.clear, lineWidth: 2)
            )
            .themed(shadow: Theme.Shadows.sm)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityHint(subtitle ?? "Double tap to select.")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.sm) {
        OptionCardView(
            icon: "drop.fill",
            title: "Chlorine",
            subtitle: "Traditional chlorine — most common",
            isSelected: true
        ) {}

        OptionCardView(
            icon: "water.waves",
            title: "Salt Water",
            subtitle: "Salt water generator",
            isSelected: false
        ) {}
    }
    .padding()
    .background(Theme.Colors.background)
}
