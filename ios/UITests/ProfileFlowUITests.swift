import XCTest

final class ProfileFlowUITests: XCTestCase {
    @MainActor
    private func launchApp() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["AYNAMA_UI_TEST_STORE"] = UUID().uuidString
        app.launchEnvironment["AYNAMA_TEST_PLACES"] = "1"
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["Create profile"].waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    private func fillProfile(_ app: XCUIApplication, name: String) {
        let nameField = app.textFields["profile-name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText(name)
        chooseCity(app)
    }

    @MainActor
    private func chooseCity(_ app: XCUIApplication) {
        let city = app.textFields["profile-city"]
        city.tap()
        city.typeText("Makkah")
        let result = app.buttons["Makkah, Saudi Arabia"]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.tap()
        XCTAssertEqual(app.staticTexts["profile-location-name"].label, "Makkah, Saudi Arabia")
        XCTAssertTrue(app.buttons["Change"].exists)
    }

    @MainActor
    private func assertProfileVisible(_ app: XCUIApplication, name: String,
                                      file: StaticString = #filePath, line: UInt = #line) {
        // The profile name follows the prayer ribbon and may need scrolling on smaller phones.
        let label = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", name + " ·")).firstMatch
        _ = label.waitForExistence(timeout: 5)
        if !label.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(label.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertTrue(label.isHittable, "The selected profile must be on screen", file: file, line: line)
    }

    @MainActor
    func testFirstProfileScreenShowsTheHeading() {
        let app = launchApp()
        XCTAssertTrue(app.staticTexts["Set up your first prayer profile"].exists)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "17-first-profile"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testCancelFromEmptyStateDoesNotCreateAProfile() {
        let app = launchApp()
        app.buttons["Create profile"].tap()
        fillProfile(app, name: "Cancelled profile")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Create profile"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Create profile"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Cancelled profile"].exists)
    }

    @MainActor
    func testSaveRequiresANameAndALocation() {
        let app = launchApp()
        app.buttons["Create profile"].tap()
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        app.textFields["profile-name"].tap()
        app.textFields["profile-name"].typeText("Home")
        XCTAssertFalse(save.isEnabled)
        chooseCity(app)
        XCTAssertTrue(save.isEnabled)
        XCTAssertFalse(app.buttons["Enter coordinates"].exists)
        app.buttons["Change"].tap()
        XCTAssertTrue(app.textFields["profile-city"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Use current location"].exists)
        // A half-typed city must not save the previous location.
        XCTAssertFalse(save.isEnabled)
        app.buttons["profile-keep-location"].tap()
        XCTAssertEqual(app.staticTexts["profile-location-name"].label, "Makkah, Saudi Arabia")
        XCTAssertTrue(save.isEnabled)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Create profile"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSaveFromBothEntryPointsSelectsAndPersistsTheNewProfile() {
        let app = launchApp()
        app.buttons["Create profile"].tap()
        fillProfile(app, name: "Home")
        XCTAssertTrue(app.buttons["Save"].isEnabled)
        app.buttons["Save"].tap()
        assertProfileVisible(app, name: "Home")
        app.buttons["New profile"].tap()
        fillProfile(app, name: "Office")
        app.buttons["Save"].tap()
        assertProfileVisible(app, name: "Office")

        app.terminate()
        app.launch()
        assertProfileVisible(app, name: "Office")
        XCTAssertFalse(app.buttons["Create profile"].exists)
    }

    @MainActor
    func testCancelFromFABKeepsTheExistingProfileSelected() {
        let app = launchApp()
        app.buttons["Create profile"].tap()
        fillProfile(app, name: "Home")
        app.buttons["Save"].tap()
        assertProfileVisible(app, name: "Home")
        app.buttons["New profile"].tap()
        fillProfile(app, name: "Cancelled profile")
        app.buttons["Cancel"].tap()
        assertProfileVisible(app, name: "Home")
        XCTAssertFalse(app.staticTexts["Cancelled profile"].exists)
        XCTAssertFalse(app.buttons["Create profile"].exists)
    }
}
