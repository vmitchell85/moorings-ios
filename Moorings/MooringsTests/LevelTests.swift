import XCTest
@testable import Moorings

/// A small fixed board with three dinghies and a vertical longboat, so these tests don't
/// depend on which boards the generator picks.
let sampleLevel = Level(number: 5, solution: ["1O1...", "..O...", ".....1", ".....O", ".AO...", ".A...."])

final class LevelTests: XCTestCase {
    func testEveryLevelHasExactlyOneSolution() {
        XCTAssertEqual(Levels.all.count, 300)
        XCTAssertEqual(Levels.all.map(\.number), Array(1...300))
        XCTAssertEqual(Set(Levels.all.map(\.solution)).count, 300, "duplicate boards")
        for level in Levels.all {
            XCTAssertLessThanOrEqual(level.buoys.count, 7, "level \(level.number)")
            XCTAssertEqual(level.solution.count, level.buoys.count, "level \(level.number)")
            XCTAssertLessThanOrEqual(level.dinghies, Board.inventory.dinghies)
            XCTAssertLessThanOrEqual(level.longboats, Board.inventory.longboats)
            let solutions = Solver.solutions(level, limit: 2)
            XCTAssertEqual(solutions.count, 1, "level \(level.number) has \(solutions.count) solutions")
            XCTAssertEqual(solutions.first, level.solution, "level \(level.number)")
            XCTAssertTrue(Solver.isSolved(level, boats: level.solution), "level \(level.number)")
        }
    }

    /// themes.json is shared with the web version, so it can gain or lose a theme
    /// without a matching Swift change.
    func testEveryThemeHasWordingAndChapterNames() {
        XCTAssertEqual(Set(Themes.all.map(\.id)), Set(ThemeText.file.themes.map(\.id)))
        XCTAssertEqual(Themes.named("no-such-theme").id, "moorings")
        let chapters = Levels.chapters(named: []).count
        for theme in Themes.all {
            XCTAssertGreaterThanOrEqual(theme.text.chapters.count, chapters, theme.id)
            XCTAssertEqual(theme.text.win.count, 2, theme.id)
            XCTAssertEqual(theme.text.last.count, 2, theme.id)
        }
    }

    func testLevelFileMatchesTheApp() throws {
        // The web version reads the stored counts and kit, so they must agree with the app's.
        let url = try XCTUnwrap(Bundle.main.url(forResource: "levels", withExtension: "json"))
        let file = try JSONDecoder().decode(LevelFile.self, from: Data(contentsOf: url))
        for (entry, level) in zip(file.levels, Levels.all) {
            XCTAssertEqual(entry.rowCounts, level.rowCounts, "level \(level.number)")
            XCTAssertEqual(entry.colCounts, level.colCounts, "level \(level.number)")
            XCTAssertEqual(entry.dinghies, level.dinghies, "level \(level.number)")
            XCTAssertEqual(entry.longboats, level.longboats, "level \(level.number)")
        }
        // Difficulty never drops, so a lower-numbered level is never harder than a higher one.
        let ramp = file.levels.map(\.difficulty)
        XCTAssertEqual(ramp, ramp.sorted())
        XCTAssertLessThan(ramp[0], ramp[299])
    }

    func testCountsTallyCoveredSquares() {
        // One vertical longboat and one dinghy in column 5, as in the GiiKER photo: the column shows 3.
        let level = Level(number: 0, solution: ["....O1", ".....A", "....OA", "......", "......", "......"])
        XCTAssertEqual(level.colCounts, [0, 0, 0, 0, 0, 3])
        XCTAssertEqual(level.rowCounts, [1, 1, 1, 0, 0, 0])
    }

    func testBoardThatMissesTheCountsDoesNotWin() {
        // This board moors its longboat at (4,1)-(5,1). Shifting it to (5,2)-(5,3) still sits
        // beside buoy (4,2) and touches nothing, but column 1 then shows 1 instead of 2.
        let level = sampleLevel
        let shifted = Set(level.solution.filter { !$0.isLong }).union([Boat(Cell(row: 5, col: 2), Cell(row: 5, col: 3))])
        XCTAssertTrue(Solver.canPair(buoys: level.buoys.sorted(), boats: Array(shifted)))
        XCTAssertTrue(Solver.touchingBoats(shifted).isEmpty)
        XCTAssertFalse(Solver.isSolved(level, boats: shifted))
    }

    func testSolverRejectsBrokenBoards() {
        let a = Cell(row: 0, col: 0), b = Cell(row: 0, col: 1), c = Cell(row: 0, col: 2)
        // Buoys at (0,3) and (2,0); a longboat at (0,1)-(0,2) and a dinghy at (2,1).
        let level = Level(number: 0, solution: [".AAO..", "......", "O1....", "......", "......", "......"])
        XCTAssertTrue(Solver.isSolved(level, boats: level.solution))
        // A longboat whose squares reach no buoy.
        XCTAssertFalse(Solver.isSolved(level, boats: [Boat(a, b), Boat(Cell(row: 2, col: 1))]))
        // A dinghy where the longboat belongs breaks the kit.
        XCTAssertFalse(Solver.isSolved(level, boats: [Boat(c), Boat(Cell(row: 2, col: 1))]))
        // Longboat and dinghy touch diagonally at (1,0)/(0,1).
        XCTAssertFalse(Solver.isSolved(level, boats: [Boat(b, c), Boat(Cell(row: 1, col: 0))]))
        // A dinghy with no buoy beside it leaves the buoy at (3,3) unmoored.
        let two = Level(number: 0, solution: ["O1....", "......", "...1..", "...O..", "......", "......"])
        XCTAssertTrue(Solver.isSolved(two, boats: two.solution))
        XCTAssertFalse(Solver.isSolved(two, boats: [Boat(Cell(row: 0, col: 1)), Boat(Cell(row: 2, col: 0))]))
    }
}

final class GameTests: XCTestCase {
    private func freshStore(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    func testLongboatTakesTwoTapsOnSideBySideSquares() {
        let defaults = freshStore("GameTests")
        // Buoys (0,1), (1,2), (3,5), (4,2); vertical longboat at (4,1)-(5,1).
        let game = Game(level: sampleLevel, progress: ProgressStore(defaults: defaults))
        game.tool = .longboat
        game.tap(Cell(row: 4, col: 1))
        XCTAssertEqual(game.pendingLongboat, Cell(row: 4, col: 1))
        game.tap(Cell(row: 5, col: 2)) // diagonal: moves the start instead of placing
        XCTAssertTrue(game.board.boats.isEmpty)
        game.tap(Cell(row: 4, col: 1))
        game.tap(Cell(row: 5, col: 1))
        XCTAssertEqual(game.board.boats, [Boat(Cell(row: 4, col: 1), Cell(row: 5, col: 1))])

        game.tool = .dinghy
        for cell in [Cell(row: 0, col: 0), Cell(row: 0, col: 2), Cell(row: 2, col: 5)] { game.tap(cell) }
        XCTAssertTrue(game.isSolved)

        // Progress survives a fresh store.
        XCTAssertTrue(ProgressStore(defaults: defaults).solved.contains(sampleLevel.number))
    }

    func testTapRemovesBoatAndUndoRestoresIt() {
        let game = Game(level: sampleLevel, progress: ProgressStore(defaults: freshStore("GameTests2")))
        game.tool = .longboat
        game.tap(Cell(row: 4, col: 1))
        game.tap(Cell(row: 5, col: 1))
        game.tap(Cell(row: 5, col: 1)) // tapping either square removes the whole longboat
        XCTAssertTrue(game.board.boats.isEmpty)
        game.undo()
        XCTAssertEqual(game.board.boats.count, 1)
        game.reset()
        XCTAssertTrue(game.board.isEmpty)
        game.undo()
        XCTAssertEqual(game.board.boats.count, 1)
    }
}
