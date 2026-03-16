import SwiftUI

/// Capsule tag showing a contextual factor (UV, Temp, Rain, etc.)
struct FeedbackTagView: View {
    let tag: FeedbackTag

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: tag.icon)
                .font(.system(size: 9, weight: .semibold))
            Text(tag.rawValue)
                .font(.system(size: 10, weight: .semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tagColor.opacity(0.15))
        .foregroundStyle(tagColor)
        .clipShape(Capsule())
    }

    private var tagColor: Color {
        switch tag {
        case .uv: Theme.V7.amber
        case .temp: Theme.V7.red
        case .rain: Theme.V7.blue
        case .wind: Theme.V7.teal
        case .crossRef: Theme.V7.purple
        case .stable: Theme.V7.green
        case .action: Theme.V7.amber
        }
    }
}
