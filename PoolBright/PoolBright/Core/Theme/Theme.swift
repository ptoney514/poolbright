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

        // AI Insight gradient -- indigo to purple for AI-powered cards
        static let aiGradient = LinearGradient(
            colors: [Color(hex: "5856D6"), Color(hex: "AF52DE")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // Teal-tinted shadow color for glassmorphism
        static let tealShadow = poolTeal.opacity(0.18)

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
        self
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 20)
            .animation(Theme.Animations.stagger(index: index), value: appeared)
    }
}
