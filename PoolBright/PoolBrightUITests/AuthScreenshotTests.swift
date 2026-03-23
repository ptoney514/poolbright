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

        // Verify key buttons are visible
        let guestButton = app.descendants(matching: .any)["try_as_guest_button"]
        XCTAssertTrue(guestButton.exists, "Try as Guest button should be visible")

        let signInButton = app.descendants(matching: .any)["sign_in_button"]
        XCTAssertTrue(signInButton.exists, "Sign In button should be visible")
    }
}
