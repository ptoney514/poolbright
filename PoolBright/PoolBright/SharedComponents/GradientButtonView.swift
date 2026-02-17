import SwiftUI

struct GradientButtonView: View {
    let title: String
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.Typography.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .padding(.vertical, Theme.Spacing.md)
                .padding(.horizontal, Theme.Spacing.xl)
                .background(Theme.Colors.ctaGradient)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md))
        }
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        GradientButtonView(title: "Get Started") {}
        GradientButtonView(title: "Save", fullWidth: false) {}
    }
    .padding()
}
