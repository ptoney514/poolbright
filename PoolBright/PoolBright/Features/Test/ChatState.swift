import Foundation

/// Finite state machine states for the guided test chat flow.
enum ChatState: String, CaseIterable {
    case idle
    case askFC
    case askPH
    case askTA
    case askCYA
    case askClarity
    case generating
    case showResults
    case askFeedback

    var prompt: String {
        switch self {
        case .idle:
            return "Tap \"Start Test\" to log your latest readings."
        case .askFC:
            return "What is your Free Chlorine (FC) reading? (ppm)\nType \"skip\" if you didn't test it."
        case .askPH:
            return "What is your pH reading?\nType \"skip\" if you didn't test it."
        case .askTA:
            return "What is your Total Alkalinity (TA) reading? (ppm)\nType \"skip\" if you didn't test it."
        case .askCYA:
            return "What is your CYA / Stabilizer reading? (ppm)\nType \"skip\" if you didn't test it."
        case .askClarity:
            return "How does your water look?\nChoose: clear, hazy, cloudy, or green."
        case .generating:
            return "Crunching the numbers..."
        case .showResults:
            return "Here are your results!"
        case .askFeedback:
            return "Was this helpful? Rate 1-5, or type any feedback."
        }
    }

    var quickReplies: [String] {
        switch self {
        case .askFC: ["3.0", "5.0", "Skip"]
        case .askPH: ["7.2", "7.4", "7.6", "Skip"]
        case .askTA: ["80", "100", "120", "Skip"]
        case .askCYA: ["30", "50", "70", "Skip"]
        case .askClarity: ["Clear", "Hazy", "Cloudy", "Green"]
        case .askFeedback: ["1", "2", "3", "4", "5"]
        default: []
        }
    }

    var next: ChatState? {
        switch self {
        case .idle: return .askFC
        case .askFC: return .askPH
        case .askPH: return .askTA
        case .askTA: return .askCYA
        case .askCYA: return .askClarity
        case .askClarity: return .generating
        case .generating: return .showResults
        case .showResults: return .askFeedback
        case .askFeedback: return nil
        }
    }

    /// Maps the FSM state to a card page index for the swipeable test flow.
    var cardPage: Int {
        switch self {
        case .idle, .askFC: return 0
        case .askPH: return 1
        case .askTA: return 2
        case .askCYA: return 3
        case .askClarity: return 4
        case .generating, .showResults, .askFeedback: return 5
        }
    }
}
