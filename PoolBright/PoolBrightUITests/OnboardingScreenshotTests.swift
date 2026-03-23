import XCTest

/// Captures screenshots of the onboarding flow (7 steps).
/// Launches WITHOUT skipping onboarding so each step is visible.
final class OnboardingScreenshotTests: ScreenshotTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        // UITestMode skips splash; -UITestOnboarding keeps onboarding visible
        app.launchArguments += ["-UITestMode", "-UITestOnboarding"]
        app.launch()
    }

    func testOnboardingFlow() throws {
        waitForAnimations(2)
        takeScreenshot(named: "01_onboarding_welcome")

        let next = waitForElement("onboarding_next")
        next.tap()
        waitForAnimations()
        takeScreenshot(named: "02_onboarding_pool_name")

        // Type a pool name so the field isn't empty
        let nameField = waitForElement("onboarding_pool_name_input")
        nameField.tap()
        nameField.typeText("My Pool")
        takeScreenshot(named: "02b_onboarding_pool_name_filled")

        next.tap()
        waitForAnimations()
        takeScreenshot(named: "03_onboarding_pool_type")

        next.tap()
        waitForAnimations()
        takeScreenshot(named: "04_onboarding_surface")

        next.tap()
        waitForAnimations()
        takeScreenshot(named: "05_onboarding_sanitizer")

        next.tap()
        waitForAnimations()
        takeScreenshot(named: "06_onboarding_volume")

        // Type a volume
        let volumeField = waitForElement("onboarding_volume_input")
        volumeField.tap()
        volumeField.typeText("15000")
        takeScreenshot(named: "06b_onboarding_volume_filled")

        next.tap()
        waitForAnimations()
        takeScreenshot(named: "07_onboarding_location")
    }
}
