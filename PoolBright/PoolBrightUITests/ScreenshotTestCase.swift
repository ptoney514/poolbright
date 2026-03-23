import XCTest

/// Base class for all screenshot UI tests.
/// Provides app launch with `-UITestMode`, screenshot capture to disk, and navigation helpers.
class ScreenshotTestCase: XCTestCase {
    var app: XCUIApplication!

    private var screenshotDir: String {
        ProcessInfo.processInfo.environment["SCREENSHOTS_DIR"]
            ?? URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent() // PoolBrightUITests/
                .deletingLastPathComponent() // PoolBright/  (project dir)
                .deletingLastPathComponent() // repo root
                .appendingPathComponent("screenshots")
                .path
    }

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-UITestMode"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Screenshot Capture

    /// Captures a screenshot, attaches it to the test report, and saves a PNG to disk.
    func takeScreenshot(named name: String) {
        let screenshot = XCUIScreen.main.screenshot()

        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        let dir = screenshotDir
        let fm = FileManager.default
        if !fm.fileExists(atPath: dir) {
            try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        }
        let path = "\(dir)/\(name).png"
        try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: path))
    }

    // MARK: - Element Helpers

    /// Waits for an element by accessibility identifier and returns it.
    @discardableResult
    func waitForElement(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.descendants(matching: .any)[identifier]
        XCTAssertTrue(
            element.waitForExistence(timeout: timeout),
            "Element '\(identifier)' did not appear within \(timeout)s"
        )
        return element
    }

    /// Taps a tab bar button by its raw tab value (home, test, insights, myPools).
    func selectTab(_ tab: String) {
        let tabButton = waitForElement("tab_\(tab)")
        tabButton.tap()
        sleep(1)
    }

    /// Pauses briefly for animations to settle before capturing a screenshot.
    func waitForAnimations(_ duration: UInt32 = 1) {
        sleep(duration)
    }
}
