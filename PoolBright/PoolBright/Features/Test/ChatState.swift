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
}
