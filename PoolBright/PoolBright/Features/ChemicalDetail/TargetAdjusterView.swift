import SwiftUI

/// +/- target adjuster control with dark raised background.
/// Displays "Target" label with decrement/increment buttons flanking the value.
struct TargetAdjusterView: View {
    let target: Double
    let chemicalType: ChemicalType
    let onAdjust: (Double) -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            Text("Target")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.V7.textSecondary(colorScheme))

            Spacer()

            HStack(spacing: Theme.Spacing.sm) {
                // Minus button
                Button {
                    onAdjust(-stepSize)
                    HapticManager.selection()
                } label: {
                    Text("\u{2212}")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.V7.textPrimary(colorScheme))
                        .frame(width: 28, height: 28)
                        .background(Theme.V7.cardBackground(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Theme.V7.cardBorder(colorScheme), lineWidth: 0.5)
                        )
                }
                .buttonStyle(.plain)

                // Target value
                Text(formattedTarget)
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.V7.teal)
                    .frame(minWidth: 48)

                // Plus button
                Button {
                    onAdjust(stepSize)
                    HapticManager.selection()
                } label: {
                    Text("+")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.V7.textPrimary(colorScheme))
                        .frame(width: 28, height: 28)
                        .background(Theme.V7.cardBackground(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Theme.V7.cardBorder(colorScheme), lineWidth: 0.5)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Theme.Spacing.sm)
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: - Computed

    private var stepSize: Double {
        switch chemicalType {
        case .fc: 0.5
        case .ph: 0.1
        case .alk: 5
        case .cya: 5
        case .cc: 0.1
        }
    }

    private var formattedTarget: String {
        if chemicalType == .ph {
            return String(format: "%.1f", target)
        }
        if target == target.rounded() {
            return String(format: "%.0f", target)
        }
        return String(format: "%.1f", target)
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        TargetAdjusterView(
            target: 3.0,
            chemicalType: .fc,
            onAdjust: { _ in }
        )
        .padding()
    }
}
