import XCTest

final class PhotoValidationUITests: XCTestCase {
    private enum Appearance: String, CaseIterable {
        case light
        case dark

        var launchArgument: String { "--appearance-\(rawValue)" }
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testInitialScreenOffersPhotoSelection() {
        for appearance in Appearance.allCases {
            let app = launch(in: appearance)
            let pickerAvailable = app.buttons["room-photo-picker"].waitForExistence(timeout: 5)
            captureScreen(app, named: "Photo selection", in: appearance)
            XCTAssertTrue(pickerAvailable, "\(appearance.rawValue) appearance")
            XCTAssertTrue(app.staticTexts["Start with a room photo"].exists)
            XCTAssertTrue(app.staticTexts["Example photo"].exists)
            XCTAssertFalse(app.staticTexts["room-photo-verdict"].exists)
        }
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

    func testCloudflarePreviewDisplaysEditedImageAfterTap() {
        for appearance in Appearance.allCases {
            let app = launch(in: appearance, fixture: "--fixture-usable", extra: "--fixture-cloudflare-success")
            let generate = app.buttons["cloudflare-preview-generate"]
            XCTAssertTrue(generate.waitForExistence(timeout: 5))
            let result = element("cloudflare-preview-image", in: app)
            XCTAssertFalse(result.exists)
            reveal(generate, in: app)
            generate.tap()
            XCTAssertTrue(result.waitForExistence(timeout: 5))
            reveal(result, in: app)
            captureScreen(app, named: "Cloudflare edited preview", in: appearance)
        }
    }

    func testCloudflarePreviewFailureOffersRetry() {
        let app = launch(in: .light, fixture: "--fixture-usable", extra: "--fixture-cloudflare-failure")
        let generate = app.buttons["cloudflare-preview-generate"]
        XCTAssertTrue(generate.waitForExistence(timeout: 5))
        reveal(generate, in: app)
        generate.tap()
        XCTAssertTrue(app.staticTexts["cloudflare-preview-error"].waitForExistence(timeout: 5))
        XCTAssertEqual(generate.label, "Try again")
        XCTAssertTrue(generate.isEnabled)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<3 where !element.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
    }

    func testTestingToolsCanOpenPhotoBenchmark() {
        let app = launch(in: .light)
        let testingTools = element("testing-tools-link", in: app)
        let initialScreen = app.scrollViews.firstMatch
        XCTAssertTrue(initialScreen.waitForExistence(timeout: 5))
        if !testingTools.isHittable {
            initialScreen.swipeUp()
        }
        XCTAssertTrue(testingTools.isHittable)
        testingTools.tap()

        let benchmark = element("photo-benchmark-link", in: app)
        XCTAssertTrue(benchmark.waitForExistence(timeout: 5))
        XCTAssertTrue(benchmark.isHittable)
        benchmark.tap()
        XCTAssertTrue(app.buttons["Choose Dataset Folder"].waitForExistence(timeout: 5))
    }

    private func assertVerdict(from fixture: String, title: String, screenshot: String) {
        for appearance in Appearance.allCases {
            let app = launch(in: appearance, fixture: fixture)
            let verdict = app.staticTexts["room-photo-verdict"]
            let verdictAvailable = verdict.waitForExistence(timeout: 5)
            if verdictAvailable, !verdict.isHittable {
                app.scrollViews.firstMatch.swipeUp()
            }
            captureScreen(app, named: screenshot, in: appearance)
            XCTAssertTrue(verdictAvailable, "\(appearance.rawValue) appearance")
            XCTAssertTrue(verdict.isHittable, "\(appearance.rawValue) appearance")
            XCTAssertEqual(verdict.label, title)
            XCTAssertTrue(app.buttons["room-photo-picker"].exists)
        }
    }

    private func launch(in appearance: Appearance, fixture: String? = nil, extra: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [appearance.launchArgument]
        if let fixture {
            app.launchArguments.append(fixture)
        }
        if let extra {
            app.launchArguments.append(extra)
        }
        app.launch()
        return app
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func captureScreen(_ app: XCUIApplication, named name: String, in appearance: Appearance) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "\(appearance.rawValue.capitalized) - \(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
