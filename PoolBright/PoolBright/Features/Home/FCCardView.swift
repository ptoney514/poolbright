import SwiftUI

/// Free Chlorine card with Combined Chlorine sub-input below a divider.
struct FCCardView: View {
    @Binding var fcText: String
    @Binding var ccText: String
    let evaluationLevel: EvaluationLevel?
    let targetRange: String
    var onTap: () -> Void = {}
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ChemicalCardView(
                chemicalType: .fc,
                valueText: $fcText,
                evaluationLevel: evaluationLevel,
                targetRange: targetRange,
                onTap: onTap
            )
            .overlay(alignment: .bottom) {
                // Divider + CC sub-input pinned below the card content
                VStack(spacing: 0) {
                    Spacer()
                    dividerWithCC
                }
            }
        }
    }

    private var dividerWithCC: some View {
        VStack(spacing: 4) {
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
                .padding(.horizontal, Theme.Spacing.sm)

            HStack(spacing: 4) {
                Text("CC")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))

                TextField("--", text: $ccText)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ccColor)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.leading)
                    .frame(width: 34)

                Text("ppm")
                    .font(.system(size: 9, weight: .regular))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.bottom, 6)
        }
    }

    /// CC color: green if <= 0.5, amber if <= 1.0, red if > 1.0, or default
    private var ccColor: Color {
        guard let value = Double(ccText) else {
            return Theme.V7.textPrimary(colorScheme)
        }
        if value <= 0.5 { return Theme.V7.green }
        if value <= 1.0 { return Theme.V7.amber }
        return Theme.V7.red
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        FCCardView(
            fcText: .constant("4.0"),
            ccText: .constant("0.2"),
            evaluationLevel: .ok,
            targetRange: "Target: 2–4 ppm"
        )
        .frame(width: 170)
        .padding()
    }
}
