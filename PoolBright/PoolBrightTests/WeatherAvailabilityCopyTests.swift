import Testing
@testable import PoolBright

@Suite("Weather Availability Copy Tests")
struct WeatherAvailabilityCopyTests {

    @Test("Home copy reports setup guidance when no pool exists")
    func homeNoPoolMessage() {
        let message = WeatherAvailabilityCopy.unavailableMessage(
            context: .home,
            hasPool: false,
            hasCoordinates: false,
            lastError: nil
        )
        #expect(message.contains("Set up a water body"))
    }

    @Test("Insights copy reports coordinate guidance when pool has no coordinates")
    func insightsNoCoordinatesMessage() {
        let message = WeatherAvailabilityCopy.unavailableMessage(
            context: .insights,
            hasPool: true,
            hasCoordinates: false,
            lastError: nil
        )
        #expect(message.contains("location coordinates"))
    }

    @Test("Explicit weather errors are surfaced directly")
    func explicitErrorWins() {
        let message = WeatherAvailabilityCopy.unavailableMessage(
            context: .home,
            hasPool: true,
            hasCoordinates: true,
            lastError: "WeatherKit request failed"
        )
        #expect(message == "WeatherKit request failed")
    }
}
