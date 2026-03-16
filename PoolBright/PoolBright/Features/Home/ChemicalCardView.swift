import SwiftUI

/// Base chemical card component for the V7 home screen 2x2 grid.
/// Displays status dot, chemical name, editable input, unit, and target range.
struct ChemicalCardView: View {
    let chemicalType: ChemicalType
    @Binding var valueText: String
    let evaluationLevel: EvaluationLevel?
    let targetRange: String
    var onTap: () -> Void = {}
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            // Top row: status dot + name + chevron
            HStack {
                HStack(spacing: 6) {
                    statusDot
                    chemicalName
                }

                Spacer(minLength: 0)

                chevron
            }

            // Input row: value + unit
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                TextField("--", text: $valueText)
                    .chemicalInputStyle(level: evaluationLevel)
                    .frame(minWidth: 40)
                    .fixedSize(horizontal: true, vertical: false)

                if !chemicalType.unit.isEmpty {
                    Text(chemicalType.unit)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                }
            }

            // Target range
            Text(targetRange)
                .font(.system(size: 9, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.2))
        }
        .padding(Theme.Spacing.sm)
        .background(Theme.V7.cardBackground(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous)
                .stroke(borderColor, lineWidth: 1)
        )
        .statusGlow(level: evaluationLevel)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .animation(.easeInOut(duration: 0.3), value: evaluationLevel)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(chemicalType.displayName)
        .accessibilityValue(valueText.isEmpty ? "no value" : "\(valueText) \(chemicalType.unit)")
    }

    // MARK: - Subviews

    private var statusDot: some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(dotColor)
            .frame(width: 10, height: 10)
    }

    private var chemicalName: some View {
        Text(chemicalType.shortLabel)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Theme.V7.textSecondary(colorScheme))
    }

    private var chevron: some View {
        Text("\u{203A}")
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(Theme.V7.textTertiary(colorScheme))
    }

    // MARK: - Computed Properties

    private var dotColor: Color {
        guard let level = evaluationLevel else {
            return Color.white.opacity(0.2)
        }
        switch level {
        case .ok: return Theme.V7.green
        case .warn: return Theme.V7.amber
        case .crit: return Theme.V7.red
        }
    }

    private var borderColor: Color {
        guard let level = evaluationLevel else {
            return Theme.V7.cardBorder(colorScheme)
        }
        switch level {
        case .ok: return Theme.V7.green.opacity(0.25)
        case .warn: return Theme.V7.amber.opacity(0.25)
        case .crit: return Theme.V7.red.opacity(0.3)
        }
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        ChemicalCardView(
            chemicalType: .fc,
            valueText: .constant("4.0"),
            evaluationLevel: .ok,
            targetRange: "Target: 2–4 ppm"
        )
        .frame(width: 170)
        .padding()
    }
}
