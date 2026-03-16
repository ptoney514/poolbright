import SwiftUI

// MARK: - V7 Card Modifier

struct V7CardModifier: ViewModifier {
    var padding: CGFloat = Theme.Spacing.md
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.V7.cardBackground(colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous)
                    .stroke(Theme.V7.cardBorder(colorScheme), lineWidth: 0.5)
            )
            .themed(shadow: Theme.Shadows.sm)
    }
}

// MARK: - Status Glow Modifier

struct StatusGlowModifier: ViewModifier {
    let level: EvaluationLevel?

    func body(content: Content) -> some View {
        content
            .shadow(color: glowColor, radius: glowRadius, x: 0, y: 0)
            .animation(.easeInOut(duration: 0.3), value: level)
    }

    private var glowColor: Color {
        guard let level else { return .clear }
        switch level {
        case .ok: return Theme.V7.green.opacity(0.2)
        case .warn: return Theme.V7.amber.opacity(0.2)
        case .crit: return Theme.V7.red.opacity(0.25)
        }
    }

    private var glowRadius: CGFloat {
        guard let level else { return 0 }
        switch level {
        case .ok: return 4
        case .warn: return 6
        case .crit: return 8
        }
    }
}

// MARK: - Chemical Input Style

struct ChemicalInputModifier: ViewModifier {
    let level: EvaluationLevel?
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .font(Theme.V7.inputFont)
            .foregroundStyle(inputColor)
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.leading)
    }

    private var inputColor: Color {
        guard let level else { return Theme.V7.textPrimary(colorScheme) }
        switch level {
        case .ok: return Theme.V7.green
        case .warn: return Theme.V7.amber
        case .crit: return Theme.V7.red
        }
    }
}

// MARK: - View Extensions

extension View {
    func v7Card(padding: CGFloat = Theme.Spacing.md) -> some View {
        modifier(V7CardModifier(padding: padding))
    }

    func statusGlow(level: EvaluationLevel?) -> some View {
        modifier(StatusGlowModifier(level: level))
    }

    func chemicalInputStyle(level: EvaluationLevel? = nil) -> some View {
        modifier(ChemicalInputModifier(level: level))
    }
}
