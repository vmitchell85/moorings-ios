import XCTest

final class PlayTests: XCTestCase {
    func testSolveLevelOneByTapping() {
        let app = XCUIApplication()
        app.launchArguments = ["-solvedLevels", "()", "-boards", ""]
        app.launch()

        app.buttons["Level 1"].tap()
        let cell = { (r: Int, c: Int) in app.descendants(matching: .any)["cell-\(r)-\(c)"] }

        // Level 1 solution: singles at (2,1), (3,3), (5,2).
        cell(2, 1).tap()
        cell(3, 3).tap()
        cell(3, 4).tap() // wrong: touches (3,3)
        XCTAssertFalse(app.staticTexts["Level solved!"].exists)
        app.buttons["Undo"].tap()
        cell(5, 2).tap()

        XCTAssertTrue(app.staticTexts["Level solved!"].waitForExistence(timeout: 3))
        app.buttons["Levels"].tap()
        XCTAssertTrue(app.buttons["Level 1, solved"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Level 2"].isEnabled)
    }
}
