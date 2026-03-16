import SwiftUI

/// Horizontal product selection buttons for choosing a treatment product.
/// Selected product gets a raised background with bright text and border highlight.
struct ProductPickerView: View {
    let products: [ChemicalProduct]
    let selectedIndex: Int
    let direction: AdjustDirection?
    let onSelect: (Int) -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            if !products.isEmpty {
                Text(directionLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.V7.textSecondary(colorScheme))
            }

            // Flex-wrap horizontal layout
            FlowLayout(spacing: Theme.Spacing.xs) {
                ForEach(Array(products.enumerated()), id: \.element.id) { index, product in
                    productButton(product, index: index)
                }
            }
        }
    }

    // MARK: - Product Button

    @ViewBuilder
    private func productButton(_ product: ChemicalProduct, index: Int) -> some View {
        let isSelected = index == selectedIndex

        Button {
            onSelect(index)
            HapticManager.selection()
        } label: {
            Text(product.name)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Theme.V7.textPrimary(colorScheme) : Theme.V7.textSecondary(colorScheme))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.white.opacity(0.08) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(
                            isSelected ? Theme.V7.blue.opacity(0.5) : Theme.V7.cardBorder(colorScheme),
                            lineWidth: isSelected ? 1 : 0.5
                        )
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Computed

    private var directionLabel: String {
        guard let direction else { return "Product" }
        switch direction {
        case .raise: return "Raise with\u{2026}"
        case .lower: return "Lower with\u{2026}"
        }
    }
}

// MARK: - Flow Layout

/// Simple flow layout that wraps items to the next line when they exceed available width.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func arrangeSubviews(
        proposal: ProposedViewSize,
        subviews: Subviews
    ) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            positions.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            totalWidth = max(totalWidth, currentX - spacing)
        }

        return (
            size: CGSize(width: totalWidth, height: currentY + lineHeight),
            positions: positions
        )
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        ProductPickerView(
            products: ProductCatalog.fcProducts,
            selectedIndex: 0,
            direction: .raise,
            onSelect: { _ in }
        )
        .padding()
    }
}
