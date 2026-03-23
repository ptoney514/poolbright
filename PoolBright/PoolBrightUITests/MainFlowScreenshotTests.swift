import XCTest

/// Captures screenshots of the main app flow with seeded test data.
/// Launches in full UITestMode (onboarding + auth skipped, data seeded).
final class MainFlowScreenshotTests: ScreenshotTestCase {

    // MARK: - Home Tab

    func testHomeScreen() throws {
        waitForAnimations(2)
        takeScreenshot(named: "10_home_screen")
    }

    // MARK: - Chemical Detail

    func testChemicalDetailFC() throws {
        waitForAnimations(2)

        let fcCard = waitForElement("chemical_card_fc")
        fcCard.tap()
        waitForAnimations()
        takeScreenshot(named: "11_chemical_detail_fc")
    }

    func testChemicalDetailPH() throws {
        waitForAnimations(2)

        let phCard = waitForElement("chemical_card_ph")
        phCard.tap()
        waitForAnimations()
        takeScreenshot(named: "12_chemical_detail_ph")
    }

    // MARK: - Test Chat Tab

    func testTestChatInitial() throws {
        selectTab("test")
        waitForAnimations()
        takeScreenshot(named: "13_test_chat_initial")
    }

    func testTestChatAfterInput() throws {
        selectTab("test")
        waitForAnimations()

        let chatInput = waitForElement("chat_input")
        chatInput.tap()
        chatInput.typeText("5")

        let sendButton = waitForElement("chat_send_button")
        sendButton.tap()
        waitForAnimations()
        takeScreenshot(named: "14_test_chat_after_fc")
    }

    // MARK: - Insights Tab

    func testInsightsScreen() throws {
        selectTab("insights")
        waitForAnimations()
        takeScreenshot(named: "15_insights")
    }

    // MARK: - History (from Insights)

    func testHistoryScreen() throws {
        selectTab("insights")
        waitForAnimations()

        // History link may not exist if insights are locked (guest mode)
        let historyLink = app.descendants(matching: .any)["view_full_history_link"]
        if historyLink.waitForExistence(timeout: 3) {
            historyLink.tap()
            waitForAnimations()
            takeScreenshot(named: "16_history")
        } else {
            // Insights locked — screenshot whatever is shown
            takeScreenshot(named: "16_insights_locked")
        }
    }

    // MARK: - My Pools Tab

    func testMyPoolsScreen() throws {
        selectTab("myPools")
        waitForAnimations()
        takeScreenshot(named: "17_my_pools")
    }

    // MARK: - Profile Screen

    func testProfileScreen() throws {
        selectTab("myPools")
        waitForAnimations()

        let profileButton = waitForElement("profile_button")
        profileButton.tap()
        waitForAnimations()
        takeScreenshot(named: "18_profile")
    }
}
