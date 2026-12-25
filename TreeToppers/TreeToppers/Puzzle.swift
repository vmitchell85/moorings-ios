import Foundation

/// Rules of Tree Toppers, after the GiiKER board game:
/// - The board is 6x6 with fixed trees. The player places star pieces on empty cells.
/// - A single star covers one cell. A double star covers two side-by-side cells,
///   horizontal or vertical.
/// - Pieces pair one-to-one with trees: each piece has a cell directly beside
///   (up, down, left, or right of) its own tree.
/// - No two pieces touch, not even at the corners.
/// - The inventory is 7 singles and 2 doubles; each level says which pieces it uses.
/// - Optional row and column counts tally covered cells, so a double counts per cell.
enum Board {
    static let size = 6
    static let inventory = (singles: 7, doubles: 2)
}

struct Cell: Hashable, Codable, Comparable {
    let row: Int
    let col: Int

    var orthogonalNeighbors: [Cell] {
        [Cell(row: row - 1, col: col), Cell(row: row + 1, col: col),
         Cell(row: row, col: col - 1), Cell(row: row, col: col + 1)]
            .filter(\.isOnBoard)
    }

    var isOnBoard: Bool { (0..<Board.size).contains(row) && (0..<Board.size).contains(col) }

    func isBeside(_ other: Cell) -> Bool { abs(row - other.row) + abs(col - other.col) == 1 }

    func touches(_ other: Cell) -> Bool {
        self != other && abs(row - other.row) <= 1 && abs(col - other.col) <= 1
    }

    static func < (a: Cell, b: Cell) -> Bool { (a.row, a.col) < (b.row, b.col) }
}

/// A single star (one cell) or a double star (two side-by-side cells).
struct Piece: Hashable, Codable {
    let cells: [Cell]

    init(_ cells: Cell...) {
        self.cells = cells.sorted()
    }

    var isDouble: Bool { cells.count == 2 }

    func touches(_ other: Piece) -> Bool {
        cells.contains { a in other.cells.contains { a == $0 || a.touches($0) } }
    }

    func isBeside(_ tree: Cell) -> Bool { cells.contains { $0.isBeside(tree) } }
}

struct Level: Identifiable {
    let number: Int
    let trees: Set<Cell>
    let solution: Set<Piece>

    var id: Int { number }
    var singles: Int { solution.filter { !$0.isDouble }.count }
    var doubles: Int { solution.filter(\.isDouble).count }

    /// `solution` rows use "T" for a tree, "1" for a single star, and a pair of
    /// matching letters ("A", "B") for a double star.
    init(number: Int, solution rows: [String]) {
        precondition(rows.count == Board.size && rows.allSatisfy { $0.count == Board.size })
        var trees = Set<Cell>()
        var pieces = Set<Piece>()
        var doubles = [Character: [Cell]]()
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() {
                let cell = Cell(row: r, col: c)
                switch ch {
                case "T": trees.insert(cell)
                case "1": pieces.insert(Piece(cell))
                case ".": break
                default: doubles[ch, default: []].append(cell)
                }
            }
        }
        for cells in doubles.values {
            precondition(cells.count == 2 && cells[0].isBeside(cells[1]))
            pieces.insert(Piece(cells[0], cells[1]))
        }
        self.number = number
        self.trees = trees
        self.solution = pieces
    }

    /// Covered cells per row and column in the solution, shown when the hint setting is on.
    var rowCounts: [Int] { (0..<Board.size).map { r in solution.flatMap(\.cells).filter { $0.row == r }.count } }
    var colCounts: [Int] { (0..<Board.size).map { c in solution.flatMap(\.cells).filter { $0.col == c }.count } }
}

enum Solver {
    /// True when `pieces` follow every rule for `level`.
    static func isSolved(_ level: Level, pieces: Set<Piece>) -> Bool {
        guard pieces.filter({ !$0.isDouble }).count == level.singles,
              pieces.filter(\.isDouble).count == level.doubles,
              pieces.allSatisfy({ $0.cells.allSatisfy { $0.isOnBoard && !level.trees.contains($0) } }),
              touchingPieces(pieces).isEmpty else { return false }
        return canPair(trees: level.trees.sorted(), pieces: Array(pieces))
    }

    /// Pieces that touch another piece.
    static func touchingPieces(_ pieces: Set<Piece>) -> Set<Piece> {
        var bad = Set<Piece>()
        for a in pieces { for b in pieces where a != b && a.touches(b) { bad.insert(a) } }
        return bad
    }

    /// Whether each tree can be paired with its own piece beside it.
    static func canPair(trees: [Cell], pieces: [Piece]) -> Bool {
        guard trees.count == pieces.count else { return false }
        var used = Array(repeating: false, count: pieces.count)
        func assign(_ i: Int) -> Bool {
            if i == trees.count { return true }
            for (p, piece) in pieces.enumerated() where !used[p] && piece.isBeside(trees[i]) {
                used[p] = true
                if assign(i + 1) { return true }
                used[p] = false
            }
            return false
        }
        return assign(0)
    }

    /// Distinct piece sets that solve the level's trees and kit and match its row and
    /// column counts, up to `limit`.
    static func solutions(_ level: Level, limit: Int = 2) -> [Set<Piece>] {
        let trees = level.trees.sorted()
        let rowCounts = level.rowCounts, colCounts = level.colCounts
        var claimed = Array(repeating: false, count: trees.count)
        var pieces = Set<Piece>()
        var found = Set<Set<Piece>>()

        func free(_ cell: Cell) -> Bool {
            !level.trees.contains(cell) && !pieces.contains { $0.cells.contains { $0 == cell || $0.touches(cell) } }
        }

        func fitsCounts(_ piece: Piece) -> Bool {
            let cells = pieces.flatMap(\.cells) + piece.cells
            return piece.cells.allSatisfy { cell in
                cells.filter { $0.row == cell.row }.count <= rowCounts[cell.row]
                    && cells.filter { $0.col == cell.col }.count <= colCounts[cell.col]
            }
        }

        func search(_ singles: Int, _ doubles: Int) {
            guard found.count < limit else { return }
            guard let i = claimed.firstIndex(of: false) else {
                // Every piece is placed, and none overfills a row or column, so the
                // cell totals match and each count is met exactly.
                found.insert(pieces)
                return
            }
            claimed[i] = true
            var options = Set<Piece>()
            for cell in trees[i].orthogonalNeighbors where free(cell) {
                if singles > 0 { options.insert(Piece(cell)) }
                if doubles > 0 {
                    for other in cell.orthogonalNeighbors where free(other) { options.insert(Piece(cell, other)) }
                }
            }
            for piece in options where fitsCounts(piece) {
                pieces.insert(piece)
                search(singles - (piece.isDouble ? 0 : 1), doubles - (piece.isDouble ? 1 : 0))
                pieces.remove(piece)
            }
            claimed[i] = false
        }

        search(level.singles, level.doubles)
        return Array(found)
    }
}
