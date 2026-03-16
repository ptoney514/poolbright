import SwiftUI

// MARK: - V7 Palette (adaptive light/dark)

extension Theme {
    enum V7 {
        // MARK: - Adaptive Colors

        static func background(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(hex: "060a10") : Theme.Colors.background
        }

        static func cardBackground(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(hex: "0c1019") : Theme.Colors.card
        }

        static func cardBorder(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color.white.opacity(0.06) : Theme.Colors.cardStroke(.light)
        }

        static func textPrimary(_ scheme: ColorScheme) -> Color {
            Theme.Colors.adaptiveTextPrimary(scheme)
        }

        static func textSecondary(_ scheme: ColorScheme) -> Color {
            Theme.Colors.adaptiveTextSecondary(scheme)
        }

        static func textTertiary(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color.white.opacity(0.35) : Color(hex: "9ca3af")
        }

        // MARK: - Status Colors (same in both modes)

        static let blue = Color(hex: "3b82f6")
        static let teal = Color(hex: "14b8a6")
        static let green = Color(hex: "22c55e")
        static let amber = Color(hex: "f59e0b")
        static let red = Color(hex: "ef4444")
        static let purple = Color(hex: "a855f7")

        // MARK: - Layout Constants

        static let cardRadius: CGFloat = 14
        static let gridGap: CGFloat = 8

        // MARK: - Glow

        static func glowColor(for level: String) -> Color {
            switch level {
            case "ok": green.opacity(0.15)
            case "warn": amber.opacity(0.15)
            case "crit": red.opacity(0.15)
            default: Color.clear
            }
        }

        // MARK: - Gradients

        static let gaugeGradientGreen = LinearGradient(
            colors: [teal, green],
            startPoint: .leading,
            endPoint: .trailing
        )
        static let gaugeGradientAmber = LinearGradient(
            colors: [amber, Color(hex: "d97706")],
            startPoint: .leading,
            endPoint: .trailing
        )
        static let gaugeGradientRed = LinearGradient(
            colors: [red, Color(hex: "dc2626")],
            startPoint: .leading,
            endPoint: .trailing
        )

        static let suggestionGradient = LinearGradient(
            colors: [purple.opacity(0.15), purple.opacity(0.05)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // MARK: - Typography

        static let inputFont = Font.system(.title2, design: .monospaced, weight: .bold)
        static let heroValueFont = Font.system(size: 52, weight: .bold, design: .monospaced)
        static let dosingFont = Font.system(size: 28, weight: .bold, design: .monospaced)

        // MARK: - Component helpers

        static func inputBackground(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(hex: "0a0e16") : Color(uiColor: .secondarySystemBackground)
        }

        static func gaugeTrack(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(hex: "141a24") : Color(hex: "e5e7eb")
        }

        static func chipBackground(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color(hex: "0c1019") : Theme.Colors.chipSurface(.light)
        }

        static func chipBorder(_ scheme: ColorScheme) -> Color {
            scheme == .dark ? Color.white.opacity(0.06) : Theme.Colors.chipStroke(.light)
        }
    }
}
