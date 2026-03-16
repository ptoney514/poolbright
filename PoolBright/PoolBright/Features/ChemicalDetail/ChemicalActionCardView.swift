import SwiftUI

/// Recommendation card containing the target adjuster, product picker, dosing result,
/// and log button. Tints blue when action is needed, green when all is good.
struct ChemicalActionCardView: View {
    @Bindable var viewModel: ChemicalDetailViewModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: headerIcon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accentColor)

                Text(headerText)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.V7.textPrimary(colorScheme))
            }

            // Why explanation
            if let evaluation = viewModel.evaluation {
                Text(evaluation.feedback)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Theme.V7.textSecondary(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if viewModel.needsAction {
                // Target adjuster
                TargetAdjusterView(
                    target: viewModel.adjustableTarget,
                    chemicalType: viewModel.chemicalType,
                    onAdjust: { delta in
                        viewModel.adjustTarget(by: delta)
                    }
                )

                // Product picker
                if !viewModel.products.isEmpty {
                    ProductPickerView(
                        products: viewModel.products,
                        selectedIndex: viewModel.selectedProductIndex,
                        direction: viewModel.selectedProduct?.direction,
                        onSelect: { index in
                            viewModel.selectProduct(at: index)
                        }
                    )
                }

                // Dosing result
                DosingResultView(
                    dosingResult: viewModel.dosingResult,
                    needsAction: viewModel.needsAction
                )

                // Log button
                if let result = viewModel.dosingResult, !result.isWrongDirection, result.amount > 0 {
                    LogAdditionButton(
                        hasLogged: viewModel.hasLogged,
                        isEnabled: true,
                        onLog: {
                            viewModel.logAddition()
                        }
                    )
                }
            } else {
                // All good state
                DosingResultView(
                    dosingResult: nil,
                    needsAction: false
                )
            }
        }
        .v7Card()
        .overlay(
            RoundedRectangle(cornerRadius: Theme.V7.cardRadius, style: .continuous)
                .stroke(accentColor.opacity(0.15), lineWidth: 0.5)
        )
    }

    // MARK: - Computed

    private var accentColor: Color {
        viewModel.needsAction ? Theme.V7.blue : Theme.V7.green
    }

    private var headerIcon: String {
        viewModel.needsAction ? "wrench.adjustable.fill" : "checkmark.seal.fill"
    }

    private var headerText: String {
        viewModel.needsAction ? "Recommendation" : "Looking Good"
    }
}

#Preview {
    // Note: Preview requires a ModelContainer; shown as placeholder
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        Text("ChemicalActionCardView requires a ModelContext for preview")
            .foregroundStyle(Theme.V7.textSecondary(.dark))
            .padding()
    }
}
