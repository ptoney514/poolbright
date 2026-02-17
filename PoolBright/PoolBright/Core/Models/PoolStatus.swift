import SwiftUI

enum PoolStatus: String, Codable, CaseIterable {
    case good
    case attention
    case urgent

    var label: String {
        switch self {
        case .good: "Good"
        case .attention: "Attention"
        case .urgent: "Urgent"
        }
    }

    var color: Color {
        switch self {
        case .good: Theme.Colors.success
        case .attention: Theme.Colors.warning
        case .urgent: Theme.Colors.error
        }
    }

    var icon: String {
        switch self {
        case .good: "checkmark.circle.fill"
        case .attention: "exclamationmark.triangle.fill"
        case .urgent: "xmark.octagon.fill"
        }
    }
}
