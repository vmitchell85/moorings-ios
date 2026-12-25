import XCTest
@testable import TreeToppers

final class LevelTests: XCTestCase {
    func testEveryLevelHasExactlyOneSolution() {
        XCTAssertEqual(Levels.all.count, 10)
        for level in Levels.all {
            XCTAssertLessThanOrEqual(level.trees.count, 7, "level \(level.number)")
            XCTAssertEqual(level.solution.count, level.trees.count, "level \(level.number)")
            XCTAssertLessThanOrEqual(level.singles, Board.inventory.singles)
            XCTAssertLessThanOrEqual(level.doubles, Board.inventory.doubles)
            let solutions = Solver.solutions(level, limit: 5)
            XCTAssertEqual(solutions.count, 1, "level \(level.number) has \(solutions.count) solutions")
            XCTAssertEqual(solutions.first, level.solution, "level \(level.number)")
            XCTAssertTrue(Solver.isSolved(level, pieces: level.solution), "level \(level.number)")
        }
    }

    func testCountsTallyCoveredCells() {
        // One vertical double and one single in column 5, as in the GiiKER photo: the column shows 3.
        let level = Level(number: 0, solution: ["....T1", ".....A", "....TA", "......", "......", "......"])
        XCTAssertEqual(level.colCounts, [0, 0, 0, 0, 0, 3])
        XCTAssertEqual(level.rowCounts, [1, 1, 1, 0, 0, 0])
    }

    func testSolverRejectsBrokenBoards() {
        let a = Cell(row: 0, col: 0), b = Cell(row: 0, col: 1), c = Cell(row: 0, col: 2)
        // Trees at (0,3) and (2,0); a double at (0,1)-(0,2) and a single at (2,1).
        let level = Level(number: 0, solution: [".AAT..", "......", "T1....", "......", "......", "......"])
        XCTAssertTrue(Solver.isSolved(level, pieces: level.solution))
        // A double whose cells reach no tree.
        XCTAssertFalse(Solver.isSolved(level, pieces: [Piece(a, b), Piece(Cell(row: 2, col: 1))]))
        // Right pieces in the right places, but a single where the double belongs breaks the kit.
        XCTAssertFalse(Solver.isSolved(level, pieces: [Piece(c), Piece(Cell(row: 2, col: 1))]))
        // Double and single touch diagonally at (1,0)/(0,1).
        XCTAssertFalse(Solver.isSolved(level, pieces: [Piece(b, c), Piece(Cell(row: 1, col: 0))]))
        // A star with no tree beside it leaves the tree at (3,3) without a star.
        let two = Level(number: 0, solution: ["T1....", "......", "...1..", "...T..", "......", "......"])
        XCTAssertTrue(Solver.isSolved(two, pieces: two.solution))
        XCTAssertFalse(Solver.isSolved(two, pieces: [Piece(Cell(row: 0, col: 1)), Piece(Cell(row: 2, col: 0))]))
    }
}

final class GameTests: XCTestCase {
    func testDoubleTakesTwoTapsOnSideBySideSquares() {
        let defaults = UserDefaults(suiteName: "GameTests")!
        defaults.removePersistentDomain(forName: "GameTests")
        // Level 5: trees (0,1), (1,2), (3,5), (4,2); vertical double at (4,1)-(5,1).
        let game = Game(level: Levels.all[4], progress: ProgressStore(defaults: defaults))
        game.tool = .double
        game.tap(Cell(row: 4, col: 1))
        XCTAssertEqual(game.pendingDouble, Cell(row: 4, col: 1))
        game.tap(Cell(row: 5, col: 2)) // diagonal: moves the start instead of placing
        XCTAssertTrue(game.board.pieces.isEmpty)
        game.tap(Cell(row: 4, col: 1))
        game.tap(Cell(row: 5, col: 1))
        XCTAssertEqual(game.board.pieces, [Piece(Cell(row: 4, col: 1), Cell(row: 5, col: 1))])

        game.tool = .single
        for cell in [Cell(row: 0, col: 0), Cell(row: 0, col: 2), Cell(row: 2, col: 5)] { game.tap(cell) }
        XCTAssertTrue(game.isSolved)

        // Progress survives a fresh store.
        XCTAssertTrue(ProgressStore(defaults: defaults).solved.contains(5))
    }

    func testTapRemovesPieceAndUndoRestoresIt() {
        let defaults = UserDefaults(suiteName: "GameTests2")!
        defaults.removePersistentDomain(forName: "GameTests2")
        let game = Game(level: Levels.all[4], progress: ProgressStore(defaults: defaults))
        game.tool = .double
        game.tap(Cell(row: 4, col: 1))
        game.tap(Cell(row: 5, col: 1))
        game.tap(Cell(row: 5, col: 1)) // tapping either cell removes the whole double
        XCTAssertTrue(game.board.pieces.isEmpty)
        game.undo()
        XCTAssertEqual(game.board.pieces.count, 1)
        game.reset()
        XCTAssertTrue(game.board.isEmpty)
        game.undo()
        XCTAssertEqual(game.board.pieces.count, 1)
    }
}
