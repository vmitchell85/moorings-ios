import Foundation
import Observation

/// What the player has put on a level's board.
struct BoardState: Codable, Equatable {
    var pieces: Set<Piece> = []
    var dots: Set<Cell> = []

    var isEmpty: Bool { pieces.isEmpty && dots.isEmpty }

    func piece(at cell: Cell) -> Piece? { pieces.first { $0.cells.contains(cell) } }
}

/// Saved progress: which levels are solved and each level's board in progress.
@Observable
final class ProgressStore {
    private(set) var solved: Set<Int>
    private var boards: [Int: BoardState]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        solved = Set(defaults.array(forKey: "solvedLevels") as? [Int] ?? [])
        if let data = defaults.data(forKey: "boards"),
           let saved = try? JSONDecoder().decode([Int: BoardState].self, from: data) {
            boards = saved
        } else {
            boards = [:]
        }
    }

    func isUnlocked(_ level: Level) -> Bool {
        level.number == 1 || solved.contains(level.number - 1) || solved.contains(level.number)
    }

    func board(for level: Level) -> BoardState { boards[level.number] ?? BoardState() }

    func save(_ board: BoardState, for level: Level) {
        boards[level.number] = board
        persist()
    }

    func markSolved(_ level: Level) {
        solved.insert(level.number)
        persist()
    }

    func resetAll() {
        solved = []
        boards = [:]
        persist()
    }

    private func persist() {
        defaults.set(Array(solved).sorted(), forKey: "solvedLevels")
        defaults.set(try? JSONEncoder().encode(boards), forKey: "boards")
    }
}

enum Tool {
    case single, double, dot
}

/// One level being played.
@Observable
final class Game {
    let level: Level
    private(set) var board: BoardState
    var tool: Tool = .single { didSet { pendingDouble = nil } }
    /// First cell of a double star the player is placing; the next tap beside it completes it.
    private(set) var pendingDouble: Cell?
    private var history: [BoardState] = []
    private let progress: ProgressStore

    init(level: Level, progress: ProgressStore) {
        self.level = level
        self.progress = progress
        board = progress.board(for: level)
    }

    var canUndo: Bool { !history.isEmpty }
    var isSolved: Bool { Solver.isSolved(level, pieces: board.pieces) }
    var placedSingles: Int { board.pieces.filter { !$0.isDouble }.count }
    var placedDoubles: Int { board.pieces.filter(\.isDouble).count }

    /// Tapping a piece removes it. On an empty cell, the single tool places a star, the dot
    /// tool toggles a dot, and the double tool takes two taps on side-by-side cells.
    func tap(_ cell: Cell) {
        guard !level.trees.contains(cell), !isSolved else { return }
        if let piece = board.piece(at: cell) {
            pendingDouble = nil
            apply { $0.pieces.remove(piece) }
            return
        }
        switch tool {
        case .single:
            apply { $0.dots.remove(cell); $0.pieces.insert(Piece(cell)) }
        case .dot:
            apply { if $0.dots.remove(cell) == nil { $0.dots.insert(cell) } }
        case .double:
            if let first = pendingDouble, first.isBeside(cell) {
                pendingDouble = nil
                apply { $0.dots.subtract([first, cell]); $0.pieces.insert(Piece(first, cell)) }
            } else {
                pendingDouble = pendingDouble == cell ? nil : cell
            }
        }
    }

    func undo() {
        guard let previous = history.popLast() else { return }
        pendingDouble = nil
        board = previous
        progress.save(board, for: level)
    }

    func reset() {
        guard !board.isEmpty else { return }
        pendingDouble = nil
        apply { $0 = BoardState() }
    }

    /// Pieces that break a rule on their own: touching another piece, or with no tree beside them.
    var conflicts: Set<Piece> {
        Solver.touchingPieces(board.pieces)
            .union(board.pieces.filter { piece in !level.trees.contains(where: piece.isBeside) })
    }

    func coveredInRow(_ row: Int) -> Int { board.pieces.flatMap(\.cells).filter { $0.row == row }.count }
    func coveredInColumn(_ col: Int) -> Int { board.pieces.flatMap(\.cells).filter { $0.col == col }.count }

    private func apply(_ change: (inout BoardState) -> Void) {
        var next = board
        change(&next)
        guard next != board else { return }
        history.append(board)
        board = next
        progress.save(board, for: level)
        if isSolved { progress.markSolved(level) }
    }

    #if DEBUG
    /// Screenshot hook: `-demo solved` places the solution; `-demo partial` places two
    /// solution pieces, one piece touching them, a dot, and a half-placed double.
    func applyDemo(_ demo: String?) {
        let solution = level.solution.sorted { $0.cells[0] < $1.cells[0] }
        switch demo {
        case "solved":
            apply { $0 = BoardState(pieces: level.solution) }
        case "partial":
            apply { state in
                state.pieces = Set(solution.filter { !$0.isDouble }.prefix(2))
                let anchor = state.pieces.flatMap(\.cells).sorted()[0]
                if let near = Cell.all.first(where: { anchor.touches($0) && !level.trees.contains($0) && state.piece(at: $0) == nil }) {
                    state.pieces.insert(Piece(near))
                }
                if let far = Cell.all.reversed().first(where: { cell in
                    !level.trees.contains(cell) && !state.pieces.contains { $0.touches(Piece(cell)) }
                }) {
                    state.dots.insert(far)
                }
            }
            if let double = solution.first(where: \.isDouble) {
                tool = .double
                tap(double.cells[0])
            }
        default:
            break
        }
    }
    #endif
}

extension Cell {
    static let all: [Cell] = (0..<Board.size).flatMap { r in (0..<Board.size).map { Cell(row: r, col: $0) } }
}
