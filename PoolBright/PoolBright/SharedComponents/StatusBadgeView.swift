import SwiftUI

struct StatusBadgeView: View {
    let status: PoolStatus
    var size: BadgeSize = .small

    enum BadgeSize {
        case small
        case large
    }

    var body: some View {
        HStack(spacing: Theme.Spacing.xxs) {
            Image(systemName: status.icon)
                .font(size == .small ? Theme.Typography.caption : Theme.Typography.subheadline)
            Text(status.label)
                .font(size == .small ? Theme.Typography.caption : Theme.Typography.subheadline)
                .fontWeight(.semibold)
        }
        .padding(.horizontal, size == .small ? Theme.Spacing.xs : Theme.Spacing.sm)
        .padding(.vertical, size == .small ? Theme.Spacing.xxs : Theme.Spacing.xs)
        .background(status.color.opacity(0.15))
        .foregroundStyle(status.color)
        .clipShape(Capsule())
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        ForEach(PoolStatus.allCases, id: \.self) { status in
            HStack(spacing: Theme.Spacing.md) {
                StatusBadgeView(status: status, size: .small)
                StatusBadgeView(status: status, size: .large)
            }
        }
    }
    .padding()
}
