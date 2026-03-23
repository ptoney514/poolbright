import XCTest

/// Captures a screenshot of the auth entry screen.
/// Launches with onboarding completed but auth NOT skipped.
final class AuthScreenshotTests: ScreenshotTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        // UITestMode + UITestShowAuth: skips onboarding but shows auth entry
        app.launchArguments += ["-UITestMode", "-UITestShowAuth"]
        app.launch()
    }

    func testAuthEntryScreen() throws {
        waitForAnimations(2)
        takeScreenshot(named: "08_auth_entry")
    }
}
