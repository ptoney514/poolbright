import Foundation

/// A single message in the guided test chat flow.
struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let timestamp: Date
    var dosageOutput: DosageOutput?

    init(text: String, isUser: Bool, dosageOutput: DosageOutput? = nil) {
        self.text = text
        self.isUser = isUser
        self.timestamp = Date()
        self.dosageOutput = dosageOutput
    }
}
