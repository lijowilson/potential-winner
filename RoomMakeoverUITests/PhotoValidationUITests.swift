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
        let app = launch(in: .light, fixture: "--fixture-unsupported")
        XCTAssertFalse(element("plan-room-button", in: app).exists)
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

    func testUsablePhotoCanCreateRoomAdvicePlan() {
        for appearance in Appearance.allCases {
            let app = launch(in: appearance, fixture: "--fixture-usable")
            let plan = element("plan-room-button", in: app)
            XCTAssertTrue(plan.waitForExistence(timeout: 5))
            if !plan.isHittable { app.scrollViews.firstMatch.swipeUp() }
            plan.tap()

            let keepItem = app.textFields["keep-item-field"]
            XCTAssertTrue(keepItem.waitForExistence(timeout: 5))
            keepItem.tap()
            keepItem.typeText("grey sofa")
            keepItem.typeText("\n")
            let showPlan = element("show-room-advice-button", in: app)
            if !showPlan.isHittable { app.scrollViews.firstMatch.swipeUp() }
            XCTAssertTrue(showPlan.isHittable)
            captureScreen(app, named: "Plan setup", in: appearance)
            showPlan.tap()

            let loading = element("room-advice-loading", in: app)
            XCTAssertTrue(loading.waitForExistence(timeout: 2))
            let title = element("room-advice-title", in: app)
            XCTAssertTrue(title.waitForExistence(timeout: 5))
            captureScreen(app, named: "Advice plan", in: appearance)
            XCTAssertEqual(title.label, "A plan around your grey sofa")
            XCTAssertTrue(app.staticTexts["Goal: More open"].exists)
            XCTAssertTrue(app.staticTexts["1"].exists)
            XCTAssertTrue(app.staticTexts["2"].exists)
            XCTAssertTrue(app.staticTexts["3"].exists)
        }
    }

    func testRoomAdviceRequiresKeepItemAndSupportsLessClutteredGoal() {
        let app = launch(in: .light, fixture: "--fixture-usable")
        let plan = element("plan-room-button", in: app)
        XCTAssertTrue(plan.waitForExistence(timeout: 5))
        if !plan.isHittable { app.scrollViews.firstMatch.swipeUp() }
        plan.tap()

        let keepItem = app.textFields["keep-item-field"]
        XCTAssertTrue(keepItem.waitForExistence(timeout: 5))
        keepItem.tap()
        keepItem.typeText("   \n")
        XCTAssertTrue(element("keep-item-validation-error", in: app).waitForExistence(timeout: 5))

        keepItem.tap()
        keepItem.typeText("bookcase\n")
        let lessCluttered = app.buttons["Less cluttered"]
        XCTAssertTrue(lessCluttered.waitForExistence(timeout: 5))
        lessCluttered.tap()
        let showPlan = element("show-room-advice-button", in: app)
        if !showPlan.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(showPlan.isHittable)
        showPlan.tap()

        let title = element("room-advice-title", in: app)
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "A plan around your bookcase")
        XCTAssertTrue(app.staticTexts["Goal: Less cluttered"].exists)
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

    private func launch(in appearance: Appearance, fixture: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [appearance.launchArgument]
        if let fixture {
            app.launchArguments.append(fixture)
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
