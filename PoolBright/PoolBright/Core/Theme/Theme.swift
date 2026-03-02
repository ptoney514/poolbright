import SwiftUI

enum Theme {
    // MARK: - Colors
    enum Colors {
        static let midnight = Color(hex: "04112F")
        static let blueDepth = Color(hex: "0B2E7A")
        static let azure = Color(hex: "1A67FF")
        static let poolTeal = Color(hex: "158CFF")
        static let accent = Color(hex: "29D2FF")
        static let success = Color(hex: "27AE60")
        static let warning = Color(hex: "F5A623")
        static let error = Color(hex: "E74C3C")
        static let background = Color(hex: "EDF3FF")
        static let card = Color.white
        static let textPrimary = Color(hex: "0F214D")
        static let textSecondary = Color(hex: "5F7298")

        // Dark mode variants
        static let backgroundDark = Color(hex: "020916")
        static let cardDark = Color(hex: "0B1837")
        static let textPrimaryDark = Color(hex: "E6EEFF")
        static let textSecondaryDark = Color(hex: "A8B9DA")

        // Glass and overlay
        static let glassStroke = Color.white.opacity(0.26)
        static let tabBarOverlay = LinearGradient(
            colors: [Color.white.opacity(0.18), Color(hex: "0C3FA0").opacity(0.24)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        static let activeTabGradient = LinearGradient(
            colors: [Color.white.opacity(0.85), Color(hex: "D8E7FF").opacity(0.86)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Gradients
        static let headerGradient = LinearGradient(
            colors: [midnight, blueDepth, azure],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let accentGradient = LinearGradient(
            colors: [poolTeal, accent],
            startPoint: .leading,
            endPoint: .trailing
        )

        static let ctaGradient = LinearGradient(
            colors: [Color(hex: "0E4CD4"), poolTeal, accent],
            startPoint: .leading,
            endPoint: .trailing
        )

        // Insight gradient
        static let aiGradient = LinearGradient(
            colors: [Color(hex: "0C4DFF"), Color(hex: "2EC7FF")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let tealShadow = azure.opacity(0.2)

        // Adaptive helpers -- pick light/dark based on colorScheme
        static func adaptiveBackground(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? backgroundDark : background
        }

        static func adaptiveCard(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? cardDark : card
        }

        static func adaptiveTextPrimary(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? textPrimaryDark : textPrimary
        }

        static func adaptiveTextSecondary(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? textSecondaryDark : textSecondary
        }
    }

    // MARK: - Glass (Glassmorphism Presets)
    enum Glass {
        /// Standard glass card corner radius
        static let cornerRadius: CGFloat = Radii.xl

        /// Subtle white border opacity for glass edges
        static let borderOpacity: Double = 0.25

        /// Teal shadow radius for glass elevation
        static let shadowRadius: CGFloat = 12

        /// Teal shadow vertical offset
        static let shadowY: CGFloat = 6
    }

    // MARK: - Typography
    enum Typography {
        static let largeTitle = Font.system(.largeTitle, design: .default, weight: .bold)
        static let title = Font.system(.title, design: .default, weight: .bold)
        static let title2 = Font.system(.title2, design: .default, weight: .bold)
        static let title3 = Font.system(.title3, design: .default, weight: .semibold)
        static let headline = Font.system(.headline, design: .default, weight: .semibold)
        static let body = Font.system(.body, design: .default, weight: .regular)
        static let callout = Font.system(.callout, design: .default, weight: .regular)
        static let subheadline = Font.system(.subheadline, design: .default, weight: .regular)
        static let footnote = Font.system(.footnote, design: .default, weight: .regular)
        static let caption = Font.system(.caption, design: .default, weight: .regular)

        // Monospaced for chemical readings
        static let monoLarge = Font.system(.title2, design: .monospaced, weight: .bold)
        static let monoMedium = Font.system(.title3, design: .monospaced, weight: .semibold)
        static let monoSmall = Font.system(.body, design: .monospaced, weight: .medium)
        static let monoCaption = Font.system(.caption, design: .monospaced, weight: .medium)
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
        static let tealGlow = ShadowStyle(color: Colors.tealShadow, radius: 12, x: 0, y: 6)
    }

    // MARK: - Animation Presets
    enum Animations {
        /// Quick, responsive spring -- buttons, toggles, micro-interactions
        static let snappy = Animation.spring(response: 0.3, dampingFraction: 0.7)

        /// Relaxed spring -- cards sliding in, sheet presentations
        static let smooth = Animation.spring(response: 0.5, dampingFraction: 0.85)

        /// Bouncy spring -- playful reveals, success states
        static let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.5)

        /// Staggered delay for cascade reveals in lists/grids
        static func stagger(index: Int) -> Animation {
            smooth.delay(Double(index) * 0.06)
        }
    }
}

// MARK: - ShadowStyle

struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - CurvedBottomShape

/// A rectangle with a curved (concave arc) bottom edge for gradient headers.
struct CurvedBottomShape: Shape {
    var curveDepth: CGFloat = 32

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.maxX, y: 0))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - curveDepth))
        path.addQuadCurve(
            to: CGPoint(x: 0, y: rect.maxY - curveDepth),
            control: CGPoint(x: rect.midX, y: rect.maxY + curveDepth)
        )
        path.closeSubpath()
        return path
    }
}

// MARK: - View Extensions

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

    /// Glassmorphism card -- frosted material, subtle white border, teal shadow.
    func glassCard() -> some View {
        self
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Glass.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Glass.cornerRadius, style: .continuous)
                    .stroke(.white.opacity(Theme.Glass.borderOpacity), lineWidth: 0.5)
            )
            .shadow(
                color: Theme.Colors.tealShadow,
                radius: Theme.Glass.shadowRadius,
                x: 0,
                y: Theme.Glass.shadowY
            )
    }

    /// Adaptive card that switches between light and dark automatically.
    func adaptiveCardStyle(_ scheme: ColorScheme) -> some View {
        self
            .background(Theme.Colors.adaptiveCard(scheme))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
            .themed(shadow: Theme.Shadows.sm)
    }

    /// Staggered appear animation for list items.
    func staggeredAppear(index: Int, appeared: Bool) -> some View {
        modifier(StaggeredAppearModifier(index: index, appeared: appeared))
    }
}

private struct StaggeredAppearModifier: ViewModifier {
    let index: Int
    let appeared: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : (reduceMotion ? 0 : 20))
            .animation(reduceMotion ? nil : Theme.Animations.stagger(index: index), value: appeared)
    }
}
