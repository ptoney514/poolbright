import SwiftUI

/// 2-column grid assembling all 4 chemical cards (FC, pH, Alkalinity, CYA) for the V7 home screen.
struct ChemicalGridView: View {
    @Binding var fcText: String
    @Binding var ccText: String
    @Binding var phText: String
    @Binding var alkText: String
    @Binding var cyaText: String
    var evaluations: [ChemicalType: EvaluationLevel] = [:]
    var onCardTap: (ChemicalType) -> Void = { _ in }

    private let columns = [
        GridItem(.flexible(), spacing: Theme.V7.gridGap),
        GridItem(.flexible(), spacing: Theme.V7.gridGap)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: Theme.V7.gridGap) {
            FCCardView(
                fcText: $fcText,
                ccText: $ccText,
                evaluationLevel: evaluations[.fc],
                targetRange: formatRange(.fc),
                onTap: { onCardTap(.fc) }
            )
            .accessibilityIdentifier("chemical_card_fc")

            PHCardView(
                phText: $phText,
                evaluationLevel: evaluations[.ph],
                targetRange: formatRange(.ph),
                onTap: { onCardTap(.ph) }
            )
            .accessibilityIdentifier("chemical_card_ph")

            AlkCardView(
                alkText: $alkText,
                evaluationLevel: evaluations[.alk],
                targetRange: formatRange(.alk),
                onTap: { onCardTap(.alk) }
            )
            .accessibilityIdentifier("chemical_card_alk")

            CYACardView(
                cyaText: $cyaText,
                evaluationLevel: evaluations[.cya],
                targetRange: formatRange(.cya),
                onTap: { onCardTap(.cya) }
            )
            .accessibilityIdentifier("chemical_card_cya")
        }
    }

    /// Formats the default ideal range as a readable target string
    private func formatRange(_ type: ChemicalType) -> String {
        let range = type.defaultIdealRange
        let lower = formatNumber(range.lowerBound)
        let upper = formatNumber(range.upperBound)
        let unit = type.unit.isEmpty ? "" : " \(type.unit)"
        return "Target: \(lower)\u{2013}\(upper)\(unit)"
    }

    /// Formats a number, dropping the decimal if it's a whole number
    private func formatNumber(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        ChemicalGridView(
            fcText: .constant("4.0"),
            ccText: .constant("0.2"),
            phText: .constant("7.4"),
            alkText: .constant("100"),
            cyaText: .constant("40"),
            evaluations: [
                .fc: .ok,
                .ph: .ok,
                .alk: .warn,
                .cya: .ok
            ]
        )
        .padding()
    }
}
