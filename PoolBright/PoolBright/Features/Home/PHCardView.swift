import SwiftUI

/// pH card with a gradient range bar and sliding marker dot.
struct PHCardView: View {
    @Binding var phText: String
    let evaluationLevel: EvaluationLevel?
    let targetRange: String
    var onTap: () -> Void = {}

    /// Display range for the gradient bar
    private let displayMin: Double = 6.5
    private let displayMax: Double = 8.5

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ChemicalCardView(
                chemicalType: .ph,
                valueText: $phText,
                evaluationLevel: evaluationLevel,
                targetRange: targetRange,
                onTap: onTap
            )
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    Spacer()
                    dividerWithGradientBar
                }
            }
        }
    }

    private var dividerWithGradientBar: some View {
        VStack(spacing: 6) {
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
                .padding(.horizontal, Theme.Spacing.sm)

            // Gradient bar with marker
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // pH gradient: red -> amber -> green -> amber -> red
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(phGradient)
                        .frame(height: 4)

                    // Marker dot
                    if let position = markerPosition {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 8, height: 8)
                            .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                            .offset(x: position * geo.size.width - 4)
                            .animation(.easeInOut(duration: 0.3), value: position)
                    }
                }
            }
            .frame(height: 8)
            .padding(.horizontal, Theme.Spacing.sm)

            // Range labels
            HStack {
                Text(String(format: "%.1f", displayMin))
                    .font(.system(size: 8, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.15))

                Spacer()

                Text(String(format: "%.1f", displayMax))
                    .font(.system(size: 8, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.15))
            }
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.bottom, 6)
        }
    }

    private var phGradient: LinearGradient {
        LinearGradient(
            colors: [
                Theme.V7.red,
                Theme.V7.amber,
                Theme.V7.green,
                Theme.V7.green,
                Theme.V7.amber,
                Theme.V7.red
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    /// Normalized position (0...1) for the marker dot
    private var markerPosition: Double? {
        guard let value = Double(phText) else { return nil }
        let clamped = min(max(value, displayMin), displayMax)
        return (clamped - displayMin) / (displayMax - displayMin)
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        PHCardView(
            phText: .constant("7.4"),
            evaluationLevel: .ok,
            targetRange: "Target: 7.2–7.6"
        )
        .frame(width: 170)
        .padding()
    }
}
