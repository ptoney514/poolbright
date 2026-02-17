import Foundation

/// Parses natural language input for chemical readings.
struct InputParser {

    /// Attempts to parse a numeric chemical reading from user input.
    /// Returns nil if the input cannot be parsed or is a skip indicator.
    static func parse(_ input: String) -> Double? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // Skip indicators
        if canSkip(input: trimmed) {
            return nil
        }

        // Direct numeric parse
        if let value = Double(trimmed) {
            return value
        }

        // "about X" or "around X"
        if let value = parseApproximate(trimmed) {
            return value
        }

        // "X-ish" pattern
        if let value = parseIsh(trimmed) {
            return value
        }

        // Word numbers
        if let value = parseWordNumber(trimmed) {
            return value
        }

        return nil
    }

    /// Whether the input indicates the user wants to skip this reading.
    static func canSkip(input: String) -> Bool {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let skipPatterns = [
            "skip", "n/a", "na", "none", "didn't test", "didnt test",
            "not sure", "idk", "-", ""
        ]
        return skipPatterns.contains(trimmed)
    }

    // MARK: - Private

    private static func parseApproximate(_ input: String) -> Double? {
        let prefixes = ["about ", "around ", "roughly ", "maybe ", "like ", "approximately "]
        for prefix in prefixes {
            if input.hasPrefix(prefix) {
                let remainder = String(input.dropFirst(prefix.count))
                return Double(remainder)
            }
        }
        return nil
    }

    private static func parseIsh(_ input: String) -> Double? {
        if input.hasSuffix("-ish") || input.hasSuffix("ish") {
            var cleaned = input
            if cleaned.hasSuffix("-ish") {
                cleaned = String(cleaned.dropLast(4))
            } else {
                cleaned = String(cleaned.dropLast(3))
            }
            cleaned = cleaned.trimmingCharacters(in: .whitespaces)

            if let value = Double(cleaned) {
                return value
            }
            return parseWordNumber(cleaned)
        }
        return nil
    }

    private static func parseWordNumber(_ input: String) -> Double? {
        let words: [String: Double] = [
            "zero": 0, "one": 1, "two": 2, "three": 3, "four": 4,
            "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
            "ten": 10
        ]
        return words[input]
    }
}
