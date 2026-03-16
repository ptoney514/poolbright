import SwiftUI

/// Alkalinity card with a buffer meter fill bar.
struct AlkCardView: View {
    @Binding var alkText: String
    let evaluationLevel: EvaluationLevel?
    let targetRange: String
    var onTap: () -> Void = {}
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ChemicalCardView(
                chemicalType: .alk,
                valueText: $alkText,
                evaluationLevel: evaluationLevel,
                targetRange: targetRange,
                onTap: onTap
            )
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    Spacer()
                    dividerWithBufferMeter
                }
            }
        }
    }

    private var dividerWithBufferMeter: some View {
        VStack(spacing: 4) {
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
                .padding(.horizontal, Theme.Spacing.sm)

            HStack(spacing: 6) {
                Text("BUFFER")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))

                // Fill bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        // Track
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(Color.white.opacity(0.06))

                        // Fill
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(bufferColor)
                            .frame(width: geo.size.width * fillFraction)
                            .animation(.easeInOut(duration: 0.3), value: fillFraction)
                    }
                }
                .frame(height: 4)
            }
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.bottom, 6)
        }
    }

    /// Fill fraction normalized to 0...1 based on 0-200 ppm display range
    private var fillFraction: CGFloat {
        guard let value = Double(alkText) else { return 0 }
        let clamped = min(max(value, 0), 200)
        return CGFloat(clamped / 200.0)
    }

    /// Buffer bar color based on alkalinity ranges:
    /// Green: 80-120, Amber: 60-80 or 120-150, Red: <60 or >150
    private var bufferColor: Color {
        guard let value = Double(alkText) else {
            return Color.white.opacity(0.15)
        }
        if value >= 80 && value <= 120 {
            return Theme.V7.green
        }
        if (value >= 60 && value < 80) || (value > 120 && value <= 150) {
            return Theme.V7.amber
        }
        return Theme.V7.red
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        AlkCardView(
            alkText: .constant("100"),
            evaluationLevel: .ok,
            targetRange: "Target: 80–120 ppm"
        )
        .frame(width: 170)
        .padding()
    }
}
