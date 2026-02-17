import UIKit

enum HapticManager {

    enum ImpactStyle {
        case light, medium, heavy
    }

    enum NotificationStyle {
        case success, warning, error
    }

    static func impact(_ style: ImpactStyle) {
        let feedbackStyle: UIImpactFeedbackGenerator.FeedbackStyle = switch style {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        }
        UIImpactFeedbackGenerator(style: feedbackStyle).impactOccurred()
    }

    static func notification(_ style: NotificationStyle) {
        let feedbackType: UINotificationFeedbackGenerator.FeedbackType = switch style {
        case .success: .success
        case .warning: .warning
        case .error: .error
        }
        UINotificationFeedbackGenerator().notificationOccurred(feedbackType)
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
