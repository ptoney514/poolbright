import Foundation
import SwiftUI

enum ThemeVariant: String, CaseIterable, Identifiable {
    case variantA = "variant_a"
    case variantB = "variant_b"

    private static let storageKey = "themeVariant"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .variantA: "A"
        case .variantB: "B"
        }
    }

    var displayName: String {
        switch self {
        case .variantA: "Variant A"
        case .variantB: "Variant B"
        }
    }

    static var current: ThemeVariant {
        get {
            guard
                let raw = UserDefaults.standard.string(forKey: storageKey),
                let variant = ThemeVariant(rawValue: raw)
            else {
                return .variantA
            }
            return variant
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: storageKey)
        }
    }
}

enum Theme {
    // MARK: - Colors

    enum Colors {
        private struct Palette {
            let midnight: Color
            let blueDepth: Color
            let azure: Color
            let poolTeal: Color
            let accent: Color
            let success: Color
            let warning: Color
            let error: Color
            let background: Color
            let card: Color
            let textPrimary: Color
            let textSecondary: Color
            let backgroundDark: Color
            let cardDark: Color
            let textPrimaryDark: Color
            let textSecondaryDark: Color
            let glassStroke: Color
            let tealShadow: Color
            let heroStroke: Color
            let tabBarLight: Color
            let tabBarDark: Color
            let tabBarStrokeLight: Color
            let tabBarStrokeDark: Color
            let chipLight: Color
            let chipDark: Color
            let chipStrokeLight: Color
            let chipStrokeDark: Color
            let chipShadow: Color
            let selectedChipText: Color
            let headerStops: [Color]
            let accentStops: [Color]
            let ctaStops: [Color]
            let aiStops: [Color]
            let guestStops: [Color]
            let weatherStops: [Color]
            let missionStops: [Color]
            let activeTabStops: [Color]
            let activeTabStroke: Color
            let quickActionIcon: Color
            let cardStrokeLight: Color
            let cardStrokeDark: Color
        }

        private static func palette(for variant: ThemeVariant = .current) -> Palette {
            switch variant {
            case .variantA:
                Palette(
                    midnight: Color(hex: "04112F"),
                    blueDepth: Color(hex: "0B2E7A"),
                    azure: Color(hex: "1A67FF"),
                    poolTeal: Color(hex: "158CFF"),
                    accent: Color(hex: "29D2FF"),
                    success: Color(hex: "27AE60"),
                    warning: Color(hex: "F5A623"),
                    error: Color(hex: "E74C3C"),
                    background: Color(hex: "EDF3FF"),
                    card: Color.white,
                    textPrimary: Color(hex: "0F214D"),
                    textSecondary: Color(hex: "5F7298"),
                    backgroundDark: Color(hex: "020916"),
                    cardDark: Color(hex: "0B1837"),
                    textPrimaryDark: Color(hex: "E6EEFF"),
                    textSecondaryDark: Color(hex: "A8B9DA"),
                    glassStroke: Color.white.opacity(0.26),
                    tealShadow: Color(hex: "1A67FF").opacity(0.2),
                    heroStroke: Color.white.opacity(0.28),
                    tabBarLight: Color.white.opacity(0.72),
                    tabBarDark: Color(hex: "0B1837").opacity(0.72),
                    tabBarStrokeLight: Color.white.opacity(0.34),
                    tabBarStrokeDark: Color.white.opacity(0.16),
                    chipLight: Color.white,
                    chipDark: Color(hex: "0B1837"),
                    chipStrokeLight: Color.white.opacity(0.2),
                    chipStrokeDark: Color.white.opacity(0.16),
                    chipShadow: Color(hex: "04112F").opacity(0.18),
                    selectedChipText: .white,
                    headerStops: [Color(hex: "04112F"), Color(hex: "0B2E7A"), Color(hex: "1A67FF")],
                    accentStops: [Color(hex: "158CFF"), Color(hex: "29D2FF")],
                    ctaStops: [Color(hex: "0E4CD4"), Color(hex: "158CFF"), Color(hex: "29D2FF")],
                    aiStops: [Color(hex: "0C4DFF"), Color(hex: "2EC7FF")],
                    guestStops: [Color(hex: "1A67FF"), Color(hex: "158CFF")],
                    weatherStops: [Color(hex: "0B2E7A"), Color(hex: "1A67FF")],
                    missionStops: [Color(hex: "0B2E7A"), Color(hex: "158CFF")],
                    activeTabStops: [Color.white.opacity(0.85), Color(hex: "D8E7FF").opacity(0.86)],
                    activeTabStroke: Color.white.opacity(0.9),
                    quickActionIcon: .white,
                    cardStrokeLight: Color.white.opacity(0.0),
                    cardStrokeDark: Color.white.opacity(0.0)
                )
            case .variantB:
                Palette(
                    midnight: Color(hex: "0E2645"),
                    blueDepth: Color(hex: "1A4B73"),
                    azure: Color(hex: "2F739F"),
                    poolTeal: Color(hex: "1E5F86"),
                    accent: Color(hex: "E3A739"),
                    success: Color(hex: "2D8A5A"),
                    warning: Color(hex: "C9862F"),
                    error: Color(hex: "B94A3A"),
                    background: Color(hex: "F6F3EA"),
                    card: Color(hex: "FCF8F1"),
                    textPrimary: Color(hex: "122640"),
                    textSecondary: Color(hex: "627186"),
                    backgroundDark: Color(hex: "071427"),
                    cardDark: Color(hex: "11253E"),
                    textPrimaryDark: Color(hex: "EAF0FA"),
                    textSecondaryDark: Color(hex: "A9B8CD"),
                    glassStroke: Color(hex: "122640").opacity(0.12),
                    tealShadow: Color(hex: "122640").opacity(0.08),
                    heroStroke: Color(hex: "F6E7C5").opacity(0.42),
                    tabBarLight: Color(hex: "F3EBDD"),
                    tabBarDark: Color(hex: "122640").opacity(0.92),
                    tabBarStrokeLight: Color(hex: "122640").opacity(0.12),
                    tabBarStrokeDark: Color.white.opacity(0.18),
                    chipLight: Color(hex: "F1EBDD"),
                    chipDark: Color(hex: "1A3350"),
                    chipStrokeLight: Color(hex: "122640").opacity(0.14),
                    chipStrokeDark: Color.white.opacity(0.2),
                    chipShadow: Color(hex: "122640").opacity(0.1),
                    selectedChipText: Color(hex: "122640"),
                    headerStops: [Color(hex: "0E2645"), Color(hex: "1A4B73"), Color(hex: "D2A351")],
                    accentStops: [Color(hex: "1E5F86"), Color(hex: "E3A739")],
                    ctaStops: [Color(hex: "1A4B73"), Color(hex: "2F739F"), Color(hex: "E3A739")],
                    aiStops: [Color(hex: "1B466D"), Color(hex: "2A6F99")],
                    guestStops: [Color(hex: "1B466D"), Color(hex: "2A6F99")],
                    weatherStops: [Color(hex: "1B466D"), Color(hex: "2F739F")],
                    missionStops: [Color(hex: "1B466D"), Color(hex: "D2A351")],
                    activeTabStops: [Color(hex: "F1E4C8"), Color(hex: "E5D0A1")],
                    activeTabStroke: Color(hex: "122640").opacity(0.2),
                    quickActionIcon: Color(hex: "122640"),
                    cardStrokeLight: Color(hex: "122640").opacity(0.1),
                    cardStrokeDark: Color.white.opacity(0.12)
                )
            }
        }

        private static func gradient(_ stops: [Color]) -> LinearGradient {
            LinearGradient(colors: stops, startPoint: .topLeading, endPoint: .bottomTrailing)
        }

        static var midnight: Color { palette().midnight }
        static var blueDepth: Color { palette().blueDepth }
        static var azure: Color { palette().azure }
        static var poolTeal: Color { palette().poolTeal }
        static var accent: Color { palette().accent }
        static var success: Color { palette().success }
        static var warning: Color { palette().warning }
        static var error: Color { palette().error }
        static var background: Color { palette().background }
        static var card: Color { palette().card }
        static var textPrimary: Color { palette().textPrimary }
        static var textSecondary: Color { palette().textSecondary }
        static var backgroundDark: Color { palette().backgroundDark }
        static var cardDark: Color { palette().cardDark }
        static var textPrimaryDark: Color { palette().textPrimaryDark }
        static var textSecondaryDark: Color { palette().textSecondaryDark }
        static var glassStroke: Color { palette().glassStroke }
        static var tealShadow: Color { palette().tealShadow }
        static var heroStroke: Color { palette().heroStroke }
        static var onPrimaryButton: Color { palette().quickActionIcon }
        static var selectedChipText: Color { palette().selectedChipText }

        static var headerGradient: LinearGradient { gradient(palette().headerStops) }
        static var accentGradient: LinearGradient { gradient(palette().accentStops) }
        static var ctaGradient: LinearGradient { gradient(palette().ctaStops) }
        static var aiGradient: LinearGradient { gradient(palette().aiStops) }
        static var guestCardGradient: LinearGradient { gradient(palette().guestStops) }
        static var weatherCardGradient: LinearGradient { gradient(palette().weatherStops) }
        static var missionCardGradient: LinearGradient { gradient(palette().missionStops) }
        static var activeTabGradient: LinearGradient { gradient(palette().activeTabStops) }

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
            let current = palette()
            return scheme == .dark ? current.tabBarDark : current.tabBarLight
        }

        static func tabBarStroke(_ scheme: ColorScheme) -> Color {
            let current = palette()
            return scheme == .dark ? current.tabBarStrokeDark : current.tabBarStrokeLight
        }

        static func tabBarShadow(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? midnight.opacity(0.22) : midnight.opacity(0.1)
        }

        static func activeTabStroke(_ scheme: ColorScheme) -> Color {
            let current = palette()
            if ThemeVariant.current == .variantB && scheme == .dark {
                return Color.white.opacity(0.24)
            }
            return current.activeTabStroke
        }

        static func chipSurface(_ scheme: ColorScheme) -> Color {
            let current = palette()
            return scheme == .dark ? current.chipDark : current.chipLight
        }

        static func chipStroke(_ scheme: ColorScheme) -> Color {
            let current = palette()
            return scheme == .dark ? current.chipStrokeDark : current.chipStrokeLight
        }

        static func chipShadow(isSelected: Bool) -> Color {
            let current = palette()
            return current.chipShadow.opacity(isSelected ? 1.0 : 0.45)
        }

        static func cardStroke(_ scheme: ColorScheme) -> Color {
            let current = palette()
            return scheme == .dark ? current.cardStrokeDark : current.cardStrokeLight
        }
    }

    // MARK: - Glass (Glassmorphism Presets)

    enum Glass {
        static var cornerRadius: CGFloat {
            ThemeVariant.current == .variantB ? Theme.Radii.lg : Theme.Radii.xl
        }

        static var borderOpacity: Double {
            ThemeVariant.current == .variantB ? 0.18 : 0.25
        }

        static var shadowRadius: CGFloat {
            ThemeVariant.current == .variantB ? 8 : 12
        }

        static var shadowY: CGFloat {
            ThemeVariant.current == .variantB ? 4 : 6
        }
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

    @ViewBuilder
    func glassCard() -> some View {
        switch ThemeVariant.current {
        case .variantA:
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
        case .variantB:
            self
                .background(Theme.Colors.card)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Glass.cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Glass.cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.cardStroke(.light), lineWidth: 0.8)
                )
                .shadow(
                    color: Theme.Colors.midnight.opacity(0.08),
                    radius: Theme.Glass.shadowRadius,
                    x: 0,
                    y: Theme.Glass.shadowY
                )
        }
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
