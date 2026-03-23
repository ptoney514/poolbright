import XCTest

/// Captures screenshots of the main app flow with seeded test data.
/// Uses a single test method to avoid simulator relaunch issues on Xcode 26 beta.
/// Launches in full UITestMode (onboarding + auth skipped, data seeded).
final class MainFlowScreenshotTests: ScreenshotTestCase {

    func testMainAppFlowScreenshots() throws {
        // Home Tab
        waitForAnimations(2)
        takeScreenshot(named: "10_home_screen")

        // Chemical Detail — FC
        let fcCard = app.otherElements["chemical_card_fc"].firstMatch
        if fcCard.waitForExistence(timeout: 3) {
            fcCard.tap()
            waitForAnimations()
            takeScreenshot(named: "11_chemical_detail_fc")
            // Navigate back
            app.navigationBars.buttons.firstMatch.tap()
            waitForAnimations()
        }

        // Chemical Detail — pH
        let phCard = app.otherElements["chemical_card_ph"].firstMatch
        if phCard.waitForExistence(timeout: 3) {
            phCard.tap()
            waitForAnimations()
            takeScreenshot(named: "12_chemical_detail_ph")
            app.navigationBars.buttons.firstMatch.tap()
            waitForAnimations()
        }

        // Test Chat Tab — initial
        selectTab("test")
        waitForAnimations()
        takeScreenshot(named: "13_test_chat_initial")

        // Note: chat input starts disabled until the FSM presents a prompt.
        // Typing into it requires waiting for the greeting message which
        // may take variable time, so we skip interactive chat testing here.

        // Insights Tab
        selectTab("insights")
        waitForAnimations()
        takeScreenshot(named: "15_insights")

        // History (from Insights) — may be locked in guest mode
        let historyLink = app.descendants(matching: .any)["view_full_history_link"]
        if historyLink.waitForExistence(timeout: 3) {
            historyLink.tap()
            waitForAnimations()
            takeScreenshot(named: "16_history")
            app.navigationBars.buttons.firstMatch.tap()
            waitForAnimations()
        } else {
            takeScreenshot(named: "16_insights_locked")
        }

        // My Pools Tab
        selectTab("myPools")
        waitForAnimations()
        takeScreenshot(named: "17_my_pools")

        // Profile Screen
        let profileButton = app.descendants(matching: .any)["profile_button"]
        if profileButton.waitForExistence(timeout: 3) {
            profileButton.tap()
            waitForAnimations()
            takeScreenshot(named: "18_profile")
        }
    }
}
