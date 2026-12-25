import XCTest

/// Screenshot tour for checking layouts on iPad and foldable simulators. It only runs when
/// TOUR_DIR is set (pass TEST_RUNNER_TOUR_DIR to xcodebuild); screenshots land in that folder.
final class LayoutTour: XCTestCase {
    private var dir: String!
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        guard let dir = ProcessInfo.processInfo.environment["TOUR_DIR"] else {
            throw XCTSkip("Set TOUR_DIR to run the layout tour")
        }
        self.dir = dir
        app = XCUIApplication()
        app.launchArguments = ProcessInfo.processInfo.environment["TOUR_ARGS"]?
            .split(separator: " ").map(String.init) ?? []
        app.launch()
    }

    private func shot(_ name: String) {
        sleep(1)
        let prefix = ProcessInfo.processInfo.environment["TOUR_PREFIX"] ?? ""
        try? XCUIScreen.main.screenshot().pngRepresentation
            .write(to: URL(fileURLWithPath: "\(dir!)/\(prefix)\(name).png"))
    }

    /// Opens a level from the list, places a dinghy, then reports the window size.
    func testOpenLevelFromList() {
        app.buttons["Level 38"].firstMatch.tap()
        shot("opened")
        XCTAssertTrue(app.descendants(matching: .any)["cell-0-0"].waitForExistence(timeout: 3))
    }

    /// Drags the window's bottom-right corner, as iPadOS windowing and Stage Manager do,
    /// through several widths, and checks the open level and its undo history survive.
    func testResizeWindow() throws {
        app.buttons["Level 38"].firstMatch.tap()
        let cell = app.descendants(matching: .any)["cell-5-0"]
        XCTAssertTrue(cell.waitForExistence(timeout: 3))
        cell.tap()
        shot("resize_full")

        // Windows resize about their center, so each step changes the width by twice dx:
        // shrink to a wide window, a narrow one,
        // a phone-sized one, then grow back.
        let steps: [CGVector] = [CGVector(dx: -225, dy: -120), CGVector(dx: -130, dy: 0),
                                 CGVector(dx: -100, dy: 0), CGVector(dx: 350, dy: 0)]
        for (step, offset) in steps.enumerated() {
            let frame = app.windows.firstMatch.frame
            let corner = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.width - 6, dy: frame.height - 6))
            corner.press(forDuration: 0.6, thenDragTo: corner.withOffset(offset))
            sleep(2)
            print("TOUR window after step \(step): \(app.windows.firstMatch.frame)")
            shot("resize_\(step)")
            XCTAssertTrue(app.staticTexts["Level 38"].exists || app.navigationBars["Level 38"].exists,
                          "level 38 stays open at step \(step)")
            XCTAssertTrue(app.buttons["Undo"].isEnabled, "undo history survives at step \(step)")
        }
    }
}
