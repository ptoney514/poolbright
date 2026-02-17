import SwiftUI

enum Theme {
    // MARK: - Colors
    enum Colors {
        static let poolTeal = Color(hex: "0A7EA4")
        static let accent = Color(hex: "00C9A7")
        static let success = Color(hex: "27AE60")
        static let warning = Color(hex: "F5A623")
        static let error = Color(hex: "E74C3C")
        static let background = Color(hex: "F0F7FA")
        static let card = Color.white
        static let textPrimary = Color(hex: "1A2B3C")
        static let textSecondary = Color(hex: "6B8299")

        // Dark mode variants
        static let backgroundDark = Color(hex: "0D1B2A")
        static let cardDark = Color(hex: "1B2838")
        static let textPrimaryDark = Color(hex: "E8EDF2")
        static let textSecondaryDark = Color(hex: "8BA3BD")

        // Gradients
        static let headerGradient = LinearGradient(
            colors: [poolTeal, Color(hex: "0D9BBD")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let accentGradient = LinearGradient(
            colors: [accent, Color(hex: "00E6B8")],
            startPoint: .leading,
            endPoint: .trailing
        )

        static let ctaGradient = LinearGradient(
            colors: [poolTeal, accent],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // MARK: - Typography
    enum Typography {
        static let largeTitle = Font.system(size: 34, weight: .bold, design: .default)
        static let title = Font.system(size: 28, weight: .bold, design: .default)
        static let title2 = Font.system(size: 22, weight: .bold, design: .default)
        static let title3 = Font.system(size: 20, weight: .semibold, design: .default)
        static let headline = Font.system(size: 17, weight: .semibold, design: .default)
        static let body = Font.system(size: 17, weight: .regular, design: .default)
        static let callout = Font.system(size: 16, weight: .regular, design: .default)
        static let subheadline = Font.system(size: 15, weight: .regular, design: .default)
        static let footnote = Font.system(size: 13, weight: .regular, design: .default)
        static let caption = Font.system(size: 12, weight: .regular, design: .default)

        // Monospaced for chemical readings
        static let monoLarge = Font.system(size: 28, weight: .bold, design: .monospaced)
        static let monoMedium = Font.system(size: 20, weight: .semibold, design: .monospaced)
        static let monoSmall = Font.system(size: 15, weight: .medium, design: .monospaced)
        static let monoCaption = Font.system(size: 12, weight: .medium, design: .monospaced)
    }

    // MARK: - Spacing
    enum Spacing {
        static let xxxs: CGFloat = 2
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 40
        static let huge: CGFloat = 48
    }

    // MARK: - Corner Radii
    enum Radii {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let pill: CGFloat = 100
    }

    // MARK: - Shadows
    enum Shadows {
        static let sm = ShadowStyle(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
        static let md = ShadowStyle(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        static let lg = ShadowStyle(color: .black.opacity(0.15), radius: 16, x: 0, y: 8)
    }
}

struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

extension View {
    func themed(shadow: ShadowStyle) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
    }

    func cardStyle() -> some View {
        self
            .background(Theme.Colors.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg))
            .themed(shadow: Theme.Shadows.sm)
    }
}
