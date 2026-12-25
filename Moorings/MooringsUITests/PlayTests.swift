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

    /// Each placed double must cover exactly its two squares, whatever the device size, and
    /// with doubles running both across and down on the same board.
    func testDoublesCoverExactlyTheirTwoSquares() throws {
        for theme in ["moorings", "parked"] {
            let app = XCUIApplication()
            // Level 20's solution has one longboat across and one down.
            app.launchArguments = ["-theme", theme, "-openLevel", "20", "-demo", "showcase"]
            app.launch()
            let doubles = app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier BEGINSWITH 'double-'")).allElementsBoundByIndex
            XCTAssertTrue(doubles.first?.waitForExistence(timeout: 5) ?? false, "no doubles drawn")
            let ids = doubles.map(\.identifier)
            XCTAssertTrue(ids.contains { $0.hasSuffix("-across") } && ids.contains { $0.hasSuffix("-down") },
                          "level 20 needs a double each way; got \(ids)")
            for double in doubles {
                let parts = double.identifier.split(separator: "-")
                let row = try XCTUnwrap(Int(parts[1])), col = try XCTUnwrap(Int(parts[2]))
                let down = parts[3] == "down"
                let first = app.descendants(matching: .any)["cell-\(row)-\(col)"].frame
                let second = app.descendants(matching: .any)["cell-\(down ? row + 1 : row)-\(down ? col : col + 1)"].frame
                let expected = first.union(second), actual = double.frame
                for (a, e) in [(actual.minX, expected.minX), (actual.minY, expected.minY),
                               (actual.width, expected.width), (actual.height, expected.height)] {
                    XCTAssertEqual(a, e, accuracy: 1, "\(theme) \(double.identifier): \(actual) vs \(expected)")
                }
            }
            app.terminate()
        }
    }
}
