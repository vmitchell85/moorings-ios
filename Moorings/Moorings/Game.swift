import Foundation
import Observation

/// What the player has put on a level's board.
struct BoardState: Codable, Equatable {
    var boats: Set<Boat> = []
    var dots: Set<Cell> = []

    var isEmpty: Bool { boats.isEmpty && dots.isEmpty }

    func boat(at cell: Cell) -> Boat? { boats.first { $0.cells.contains(cell) } }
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

/// Keeps the open level's game alive while the layout around it changes, such as when a
/// rotation or window resize swaps the phone stack for the sidebar layout, so undo history
/// and a half-placed longboat survive.
@Observable
final class GameSession {
    private var current: Game?

    func game(for level: Level, progress: ProgressStore) -> Game {
        if let current, current.level.number == level.number { return current }
        let game = Game(level: level, progress: progress)
        #if DEBUG
        game.applyDemo(UserDefaults.standard.string(forKey: "demo"))
        #endif
        current = game
        return game
    }
}

enum Tool {
    case dinghy, longboat, dot
}

/// One level being played.
@Observable
final class Game {
    let level: Level
    private(set) var board: BoardState
    var tool: Tool = .dinghy { didSet { pendingLongboat = nil } }
    /// First square of a longboat the player is placing; the next tap beside it completes it.
    private(set) var pendingLongboat: Cell?
    private var history: [BoardState] = []
    private let progress: ProgressStore

    init(level: Level, progress: ProgressStore) {
        self.level = level
        self.progress = progress
        board = progress.board(for: level)
    }

    var canUndo: Bool { !history.isEmpty }
    var isSolved: Bool { Solver.isSolved(level, boats: board.boats) }
    var placedDinghies: Int { board.boats.filter { !$0.isLong }.count }
    var placedLongboats: Int { board.boats.filter(\.isLong).count }

    /// Tapping a boat removes it. On an empty square, the dinghy tool places a dinghy, the dot
    /// tool toggles a dot, and the longboat tool takes two taps on side-by-side squares.
    func tap(_ cell: Cell) {
        guard !level.buoys.contains(cell), !isSolved else { return }
        if let boat = board.boat(at: cell) {
            pendingLongboat = nil
            apply { $0.boats.remove(boat) }
            return
        }
        switch tool {
        case .dinghy:
            apply { $0.dots.remove(cell); $0.boats.insert(Boat(cell)) }
        case .dot:
            apply { if $0.dots.remove(cell) == nil { $0.dots.insert(cell) } }
        case .longboat:
            if let first = pendingLongboat, first.isBeside(cell) {
                pendingLongboat = nil
                apply { $0.dots.subtract([first, cell]); $0.boats.insert(Boat(first, cell)) }
            } else {
                pendingLongboat = pendingLongboat == cell ? nil : cell
            }
        }
    }

    func undo() {
        guard let previous = history.popLast() else { return }
        pendingLongboat = nil
        board = previous
        progress.save(board, for: level)
    }

    func reset() {
        guard !board.isEmpty else { return }
        pendingLongboat = nil
        apply { $0 = BoardState() }
    }

    /// Boats that break a rule on their own: touching another boat, or with no buoy beside them.
    var conflicts: Set<Boat> {
        Solver.touchingBoats(board.boats)
            .union(board.boats.filter { boat in !level.buoys.contains(where: boat.isBeside) })
    }

    var coveredCounts: (rows: [Int], cols: [Int]) { Solver.counts(board.boats) }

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
    /// solution dinghies, one boat touching them, a dot, and a half-placed longboat.
    func applyDemo(_ demo: String?) {
        let solution = level.solution.sorted { $0.cells[0] < $1.cells[0] }
        switch demo {
        case "solved":
            apply { $0 = BoardState(boats: level.solution) }
        case "partial":
            apply { state in
                state.boats = Set(solution.filter { !$0.isLong }.prefix(2))
                let anchor = state.boats.flatMap(\.cells).sorted()[0]
                if let near = Cell.all.first(where: { anchor.touches($0) && !level.buoys.contains($0) && state.boat(at: $0) == nil }) {
                    state.boats.insert(Boat(near))
                }
                if let far = Cell.all.reversed().first(where: { cell in
                    !level.buoys.contains(cell) && !state.boats.contains { $0.touches(Boat(cell)) }
                }) {
                    state.dots.insert(far)
                }
            }
            if let long = solution.first(where: \.isLong) {
                tool = .longboat
                tap(long.cells[0])
            }
        case "showcase":
            // Every kind of piece at once, for theme screenshots: the solution's longboats,
            // two dinghies, one dinghy touching them, and a dot.
            apply { state in
                state.boats = Set(solution.filter(\.isLong) + solution.filter { !$0.isLong }.prefix(2))
                let anchor = solution.filter { !$0.isLong }[0].cells[0]
                if let near = Cell.all.first(where: { anchor.touches($0) && !level.buoys.contains($0) && state.boat(at: $0) == nil }) {
                    state.boats.insert(Boat(near))
                }
                if let far = Cell.all.reversed().first(where: { cell in
                    !level.buoys.contains(cell) && !state.boats.contains { $0.touches(Boat(cell)) }
                }) {
                    state.dots.insert(far)
                }
            }
        default:
            break
        }
    }
    #endif
}
