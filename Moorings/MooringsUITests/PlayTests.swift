import XCTest

final class PlayTests: XCTestCase {
    func testSolveLevelOneByTapping() {
        let app = XCUIApplication()
        app.launchArguments = ["-solvedLevels", "()", "-boards", "", "-theme", "moorings"]
        app.launch()

        app.buttons["Level 1"].tap()
        let cell = { (r: Int, c: Int) in app.descendants(matching: .any)["cell-\(r)-\(c)"] }

        // Level 1 solution: dinghies at (4,0), (4,2), (4,5).
        cell(4, 0).tap()
        cell(4, 2).tap()
        cell(4, 1).tap() // wrong: touches both
        XCTAssertFalse(app.staticTexts["All moored!"].exists)
        app.buttons["Undo"].tap()
        cell(4, 5).tap()

        XCTAssertTrue(app.staticTexts["All moored!"].waitForExistence(timeout: 3))
        app.buttons["Levels"].tap()
        XCTAssertTrue(app.buttons["Level 1, solved"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Level 2"].isEnabled)
    }

    func testThemeChoiceSurvivesRelaunch() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["Settings"].firstMatch.tap()
        app.buttons["Parked theme"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Parked"].waitForExistence(timeout: 3))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Parked"].waitForExistence(timeout: 3))

        // Put the default back.
        app.buttons["Settings"].firstMatch.tap()
        app.buttons["Moorings theme"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Moorings"].waitForExistence(timeout: 3))
    }
}
