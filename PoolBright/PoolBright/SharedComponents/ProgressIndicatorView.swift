import SwiftUI

struct ProgressIndicatorView: View {
    let current: Int
    let total: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(0..<total, id: \.self) { step in
                Capsule()
                    .fill(step <= current ? Theme.Colors.poolTeal : Theme.Colors.poolTeal.opacity(0.2))
                    .frame(height: 4)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: current)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progress")
        .accessibilityValue("Step \(min(current + 1, total)) of \(total)")
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xxl) {
        ProgressIndicatorView(current: 0, total: 5)
        ProgressIndicatorView(current: 2, total: 5)
        ProgressIndicatorView(current: 4, total: 5)
    }
    .padding()
}
