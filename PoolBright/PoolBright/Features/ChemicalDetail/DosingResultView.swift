import SwiftUI

/// Displays the calculated dosing amount with product name, alternate measurement,
/// pool note, and weather tip. Handles wrong-direction warnings and no-action-needed states.
struct DosingResultView: View {
    let dosingResult: DosingResult?
    let needsAction: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let result = dosingResult {
            if result.isWrongDirection {
                wrongDirectionCard(result)
            } else if result.amount <= 0 {
                noActionCard
            } else {
                dosingCard(result)
            }
        } else if !needsAction {
            noActionCard
        }
    }

    // MARK: - Dosing Card

    @ViewBuilder
    private func dosingCard(_ result: DosingResult) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            // Large amount
            Text(result.amountFormatted)
                .font(Theme.V7.dosingFont)
                .foregroundStyle(Theme.V7.blue)

            // Unit label
            Text("\(result.unit) of \(result.productName)")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.V7.textSecondary(colorScheme))

            // Alternate measurement
            if let alt = result.alternateFormatted {
                Text("\u{2248} \(alt)")
                    .font(.system(size: 13, weight: .regular, design: .monospaced))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))
            }

            // Pool note
            if !result.poolNote.isEmpty {
                Text(result.poolNote)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                    .padding(.top, 2)
            }

            // Weather tip
            if let tip = result.weatherTip {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "cloud.sun.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.V7.amber)

                    Text(tip)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(Theme.V7.textSecondary(colorScheme))
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.V7.blue.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.V7.blue.opacity(0.15), lineWidth: 0.5)
        )
    }

    // MARK: - Wrong Direction

    @ViewBuilder
    private func wrongDirectionCard(_ result: DosingResult) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.V7.red)

            Text(result.warningMessage ?? "Wrong product direction")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.V7.red)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.V7.red.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.V7.red.opacity(0.2), lineWidth: 0.5)
        )
    }

    // MARK: - No Action Needed

    private var noActionCard: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.V7.green)

            Text("No action needed")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.V7.green)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(Theme.V7.green.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.V7.green.opacity(0.15), lineWidth: 0.5)
        )
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        VStack(spacing: 16) {
            DosingResultView(
                dosingResult: DosingResult(
                    amount: 32.0,
                    unit: "fl oz",
                    alternateAmount: 4.0,
                    alternateUnit: "cups",
                    productName: "Liquid Chlorine",
                    poolNote: "For 15,000 gal pool",
                    weatherTip: "High UV today - add in the evening.",
                    isWrongDirection: false,
                    warningMessage: nil
                ),
                needsAction: true
            )

            DosingResultView(
                dosingResult: nil,
                needsAction: false
            )
        }
        .padding()
    }
}
