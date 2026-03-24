import Foundation
import SwiftUI

enum Theme {
    // MARK: - Colors

    enum Colors {
        // Primary palette (Variant A — deep navy / electric blue)
        static let midnight = Color(hex: "04112F")
        static let blueDepth = Color(hex: "0B2E7A")
        static let azure = Color(hex: "1A67FF")
        static let poolTeal = Color(hex: "158CFF")
        static let accent = Color(hex: "29D2FF")
        static let success = Color(hex: "27AE60")
        static let warning = Color(hex: "F5A623")
        static let error = Color(hex: "E74C3C")

        // Light mode surfaces
        static let background = Color(hex: "EDF3FF")
        static let card = Color.white
        static let textPrimary = Color(hex: "0F214D")
        static let textSecondary = Color(hex: "5F7298")

        // Dark mode surfaces
        static let backgroundDark = Color(hex: "020916")
        static let cardDark = Color(hex: "0B1837")
        static let textPrimaryDark = Color(hex: "E6EEFF")
        static let textSecondaryDark = Color(hex: "A8B9DA")

        // Strokes & shadows
        static let glassStroke = Color.white.opacity(0.26)
        static let tealShadow = Color(hex: "1A67FF").opacity(0.2)
        static let heroStroke = Color.white.opacity(0.28)
        static let onPrimaryButton = Color.white
        static let selectedChipText = Color.white

        // Tab bar
        private static let tabBarLight = Color.white.opacity(0.72)
        private static let tabBarDark = Color(hex: "0B1837").opacity(0.72)
        private static let tabBarStrokeLight = Color.white.opacity(0.34)
        private static let tabBarStrokeDark = Color.white.opacity(0.16)

        // Chips
        private static let chipLight = Color.white
        private static let chipDark = Color(hex: "0B1837")
        private static let chipStrokeLight = Color.white.opacity(0.2)
        private static let chipStrokeDark = Color.white.opacity(0.16)
        private static let chipShadowColor = Color(hex: "04112F").opacity(0.18)

        // Card strokes
        private static let cardStrokeLight = Color.white.opacity(0.0)
        private static let cardStrokeDark = Color.white.opacity(0.0)

        // Gradients
        private static func gradient(_ stops: [Color]) -> LinearGradient {
            LinearGradient(colors: stops, startPoint: .topLeading, endPoint: .bottomTrailing)
        }

        static let headerGradient = gradient([Color(hex: "04112F"), Color(hex: "0B2E7A"), Color(hex: "1A67FF")])
        static let accentGradient = gradient([Color(hex: "158CFF"), Color(hex: "29D2FF")])
        static let ctaGradient = gradient([Color(hex: "0E4CD4"), Color(hex: "158CFF"), Color(hex: "29D2FF")])
        static let aiGradient = gradient([Color(hex: "0C4DFF"), Color(hex: "2EC7FF")])
        static let guestCardGradient = gradient([Color(hex: "1A67FF"), Color(hex: "158CFF")])
        static let weatherCardGradient = gradient([Color(hex: "0B2E7A"), Color(hex: "1A67FF")])
        static let missionCardGradient = gradient([Color(hex: "0B2E7A"), Color(hex: "158CFF")])
        static let activeTabGradient = gradient([Color.white.opacity(0.85), Color(hex: "D8E7FF").opacity(0.86)])

        // Adaptive helpers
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

        static func tabBarSurface(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? tabBarDark : tabBarLight
        }

        static func tabBarStroke(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? tabBarStrokeDark : tabBarStrokeLight
        }

        static func tabBarShadow(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? midnight.opacity(0.22) : midnight.opacity(0.1)
        }

        static func activeTabStroke(_ scheme: ColorScheme) -> Color {
            Color.white.opacity(0.9)
        }

        static func chipSurface(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? chipDark : chipLight
        }

        static func chipStroke(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? chipStrokeDark : chipStrokeLight
        }

        static func chipShadow(isSelected: Bool) -> Color {
            chipShadowColor.opacity(isSelected ? 1.0 : 0.45)
        }

        static func cardStroke(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? cardStrokeDark : cardStrokeLight
        }
    }

    // MARK: - Glass (Glassmorphism Presets)

    enum Glass {
        static let cornerRadius: CGFloat = Theme.Radii.xl
        static let borderOpacity: Double = 0.25
        static let shadowRadius: CGFloat = 12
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
        static let snappy = Animation.spring(response: 0.3, dampingFraction: 0.7)
        static let smooth = Animation.spring(response: 0.5, dampingFraction: 0.85)
        static let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.5)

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

    func adaptiveCardStyle(_ scheme: ColorScheme) -> some View {
        self
            .background(Theme.Colors.adaptiveCard(scheme))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                    .stroke(Theme.Colors.cardStroke(scheme), lineWidth: 0.8)
            )
            .themed(shadow: Theme.Shadows.sm)
    }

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
