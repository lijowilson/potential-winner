import XCTest

final class PhotoValidationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testInitialScreenOffersPhotoSelection() {
        let app = XCUIApplication()
        app.launch()

        let pickerAvailable = app.buttons["room-photo-picker"].waitForExistence(timeout: 5)
        captureScreen(app, named: "Photo selection")
        XCTAssertTrue(pickerAvailable)
        XCTAssertFalse(app.staticTexts["room-photo-verdict"].exists)
    }

    func testUsableLivingRoomVerdict() {
        assertVerdict(
            from: "--fixture-usable",
            title: "Living room photo looks usable",
            screenshot: "Usable room"
        )
    }

    func testRetakeVerdict() {
        assertVerdict(
            from: "--fixture-retake",
            title: "Try a clearer photo",
            screenshot: "Retake"
        )
    }

    func testUnsupportedVerdict() {
        assertVerdict(
            from: "--fixture-unsupported",
            title: "Choose a living room photo",
            screenshot: "Unsupported scene"
        )
    }

    private func assertVerdict(from fixture: String, title: String, screenshot: String) {
        let app = XCUIApplication()
        app.launchArguments = [fixture]
        app.launch()

        let verdict = app.staticTexts["room-photo-verdict"]
        let verdictAvailable = verdict.waitForExistence(timeout: 5)
        captureScreen(app, named: screenshot)
        XCTAssertTrue(verdictAvailable)
        XCTAssertEqual(verdict.label, title)
        XCTAssertTrue(app.buttons["room-photo-picker"].exists)
    }

    private func captureScreen(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
