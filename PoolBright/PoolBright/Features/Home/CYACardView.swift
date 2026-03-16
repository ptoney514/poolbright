import SwiftUI

/// CYA card with shield icon and UV protection status.
struct CYACardView: View {
    @Binding var cyaText: String
    let evaluationLevel: EvaluationLevel?
    let targetRange: String
    var onTap: () -> Void = {}
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ChemicalCardView(
                chemicalType: .cya,
                valueText: $cyaText,
                evaluationLevel: evaluationLevel,
                targetRange: targetRange,
                onTap: onTap
            )
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    Spacer()
                    dividerWithShieldStatus
                }
            }
        }
    }

    private var dividerWithShieldStatus: some View {
        VStack(spacing: 4) {
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
                .padding(.horizontal, Theme.Spacing.sm)

            HStack(spacing: 4) {
                Image(systemName: shieldIcon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(shieldColor)

                Text(shieldText)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(shieldColor)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.bottom, 6)
        }
    }

    /// CYA >= 30 means adequate UV protection
    private var isProtected: Bool {
        guard let value = Double(cyaText) else { return false }
        return value >= 30
    }

    private var shieldIcon: String {
        isProtected ? "shield.checkered" : "exclamationmark.shield"
    }

    private var shieldText: String {
        isProtected ? "UV shield active" : "UV exposed"
    }

    private var shieldColor: Color {
        guard Double(cyaText) != nil else {
            return Theme.V7.textTertiary(colorScheme)
        }
        return isProtected ? Theme.V7.green : Theme.V7.amber
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        VStack(spacing: 16) {
            CYACardView(
                cyaText: .constant("40"),
                evaluationLevel: .ok,
                targetRange: "Target: 30–50 ppm"
            )
            .frame(width: 170)

            CYACardView(
                cyaText: .constant("15"),
                evaluationLevel: .warn,
                targetRange: "Target: 30–50 ppm"
            )
            .frame(width: 170)
        }
        .padding()
    }
}
