import Foundation
import SwiftData
import SwiftUI

/// Drives the guided test chat as a finite state machine.
/// Each state collects one reading value; no LLM is involved.
@MainActor @Observable
final class TestChatViewModel {

    // MARK: - Published State

    var messages: [ChatMessage] = []
    var inputText: String = ""
    var chatState: ChatState = .idle
    var isInputDisabled: Bool = true
    var currentDosageOutput: DosageOutput?

    // MARK: - Collected Readings

    private var fc: Double?
    private var ph: Double?
    private var ta: Double?
    private var cya: Double?
    private var waterClarity: WaterClarity?
    private var userRating: Int?
    private var userFeedback: String?

    // MARK: - Dependencies

    private let pool: Pool
    private let modelContext: ModelContext

    init(pool: Pool, modelContext: ModelContext) {
        self.pool = pool
        self.modelContext = modelContext
    }

    // MARK: - Actions

    func startTest() {
        messages.removeAll()
        fc = nil
        ph = nil
        ta = nil
        cya = nil
        waterClarity = nil
        userRating = nil
        userFeedback = nil
        currentDosageOutput = nil
        transition(to: .askFC)
    }

    func send() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        appendUserMessage(text)
        inputText = ""
        processInput(text)
    }

    // MARK: - FSM Transitions

    private func transition(to state: ChatState) {
        chatState = state
        isInputDisabled = (state == .idle || state == .generating || state == .showResults)

        switch state {
        case .generating:
            appendAIMessage(state.prompt)
            generate()
        case .showResults:
            // Results shown via RecommendationCardView embedded in the message
            break
        default:
            appendAIMessage(state.prompt)
        }
    }

    private func processInput(_ text: String) {
        switch chatState {
        case .askFC:
            fc = InputParser.parse(text)
            if fc == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("I didn't catch that. Enter a number like 3.5, or type \"skip\".")
                return
            }
            transition(to: .askPH)

        case .askPH:
            ph = InputParser.parse(text)
            if ph == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("Please enter a pH value like 7.4, or type \"skip\".")
                return
            }
            transition(to: .askTA)

        case .askTA:
            ta = InputParser.parse(text)
            if ta == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("Please enter a TA value in ppm like 80, or type \"skip\".")
                return
            }
            transition(to: .askCYA)

        case .askCYA:
            cya = InputParser.parse(text)
            if cya == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("Please enter a CYA value in ppm like 40, or type \"skip\".")
                return
            }
            transition(to: .askClarity)

        case .askClarity:
            let lower = text.lowercased().trimmingCharacters(in: .whitespaces)
            if let clarity = WaterClarity(rawValue: lower) {
                waterClarity = clarity
                transition(to: .generating)
            } else if InputParser.canSkip(input: text) {
                waterClarity = nil
                transition(to: .generating)
            } else {
                appendAIMessage("Please choose: clear, hazy, cloudy, or green.")
            }

        case .askFeedback:
            if let rating = InputParser.parse(text), rating >= 1, rating <= 5 {
                userRating = Int(rating)
            } else {
                userFeedback = text
            }
            saveFeedback()
            appendAIMessage("Thanks for your feedback! Your reading has been saved.")
            chatState = .idle
            isInputDisabled = true

        default:
            break
        }
    }

    // MARK: - Generation

    private func generate() {
        Task {
            try await Task.sleep(for: .seconds(1.5))

            let reading = Reading(
                pool: pool,
                fc: fc,
                ph: ph,
                ta: ta,
                cya: cya,
                waterClarity: waterClarity
            )

            let output = DosageEngine.calculate(pool: pool, reading: reading)
            reading.dosageOutput = output
            currentDosageOutput = output

            modelContext.insert(reading)
            try? modelContext.save()

            WidgetDataManager.update(pool: pool, reading: reading)
            HapticManager.notification(.success)

            // Best-effort backend sync for authenticated users
            if AuthManager.shared.isAuthenticated, let serverId = pool.serverId {
                let readingRequest = CreateReadingRequest(
                    fc: fc,
                    ph: ph,
                    ta: ta,
                    cya: cya,
                    ch: nil,
                    tempF: nil,
                    waterClarity: waterClarity?.rawValue,
                    dosageOutput: nil,
                    userRating: nil,
                    userFeedback: nil
                )
                Task.detached {
                    do {
                        _ = try await APIClient.shared.createReading(poolId: serverId, reading: readingRequest)
                    } catch {
                        print("[PoolBright] Backend reading sync failed: \(error.localizedDescription)")
                    }
                }
            }

            appendAIMessage(
                "Here are your results!",
                dosageOutput: output
            )
            transition(to: .askFeedback)
        }
    }

    // MARK: - Feedback

    private func saveFeedback() {
        guard let latest = pool.readings.sorted(by: { $0.createdAt > $1.createdAt }).first else { return }
        latest.userRating = userRating
        latest.userFeedback = userFeedback
        try? modelContext.save()
    }

    // MARK: - Helpers

    private func appendUserMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
    }

    private func appendAIMessage(_ text: String, dosageOutput: DosageOutput? = nil) {
        messages.append(ChatMessage(text: text, isUser: false, dosageOutput: dosageOutput))
    }
}
