import Testing
@testable import PoolBright

@Suite("InputParser Tests")
struct InputParserTests {

    // MARK: - Numeric parsing

    @Test("Parses plain integer")
    func parsesInteger() {
        #expect(InputParser.parse("7") == 7.0)
    }

    @Test("Parses decimal value")
    func parsesDecimal() {
        #expect(InputParser.parse("7.4") == 7.4)
    }

    @Test("Parses zero")
    func parsesZero() {
        #expect(InputParser.parse("0") == 0.0)
    }

    // MARK: - Approximate parsing

    @Test("Parses 'about X' pattern")
    func parsesAbout() {
        #expect(InputParser.parse("about 2") == 2.0)
    }

    @Test("Parses 'around X' pattern")
    func parsesAround() {
        #expect(InputParser.parse("around 7.6") == 7.6)
    }

    @Test("Parses 'roughly X' pattern")
    func parsesRoughly() {
        #expect(InputParser.parse("roughly 100") == 100.0)
    }

    // MARK: - Ish parsing

    @Test("Parses 'X-ish' pattern")
    func parsesIshWithDash() {
        #expect(InputParser.parse("2-ish") == 2.0)
    }

    @Test("Parses 'Xish' pattern")
    func parsesIshWithoutDash() {
        #expect(InputParser.parse("7ish") == 7.0)
    }

    @Test("Parses 'two-ish' word pattern")
    func parsesTwoIsh() {
        #expect(InputParser.parse("two-ish") == 2.0)
    }

    // MARK: - Word numbers

    @Test("Parses word numbers")
    func parsesWordNumbers() {
        #expect(InputParser.parse("zero") == 0.0)
        #expect(InputParser.parse("five") == 5.0)
        #expect(InputParser.parse("ten") == 10.0)
    }

    // MARK: - Skip detection

    @Test("Skip keywords return nil")
    func skipReturnsNil() {
        #expect(InputParser.parse("skip") == nil)
        #expect(InputParser.parse("n/a") == nil)
        #expect(InputParser.parse("none") == nil)
    }

    @Test("canSkip detects skip patterns")
    func canSkipWorks() {
        #expect(InputParser.canSkip(input: "skip") == true)
        #expect(InputParser.canSkip(input: "Skip") == true)
        #expect(InputParser.canSkip(input: "N/A") == true)
        #expect(InputParser.canSkip(input: "didn't test") == true)
        #expect(InputParser.canSkip(input: "") == true)
    }

    @Test("canSkip rejects valid inputs")
    func canSkipRejectsValid() {
        #expect(InputParser.canSkip(input: "7.4") == false)
        #expect(InputParser.canSkip(input: "about 2") == false)
    }

    // MARK: - Edge cases

    @Test("Whitespace is trimmed")
    func trimmedInput() {
        #expect(InputParser.parse("  7.4  ") == 7.4)
    }

    @Test("Unparseable input returns nil")
    func unparseableReturnsNil() {
        #expect(InputParser.parse("banana") == nil)
        #expect(InputParser.parse("my pool is blue") == nil)
    }

    @Test("Case insensitive")
    func caseInsensitive() {
        #expect(InputParser.parse("About 3") == 3.0)
        #expect(InputParser.parse("SKIP") == nil)
    }
}
