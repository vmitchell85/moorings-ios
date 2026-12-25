import Foundation

/// Rules of Moorings, after the GiiKER board game:
/// - The board is 6x6 with fixed buoys. The player places boats on empty squares.
/// - A dinghy covers one square. A longboat covers two side-by-side squares,
///   across or down.
/// - Boats pair one-to-one with buoys: each boat has a square directly beside
///   (up, down, left, or right of) its own buoy.
/// - No two boats touch, not even at the corners.
/// - The row and column counts give how many squares boats cover there; a
///   longboat counts once per square. A board is solved only when they match.
/// - The inventory is 7 dinghies and 2 longboats; each level says which it uses.
enum Board {
    static let size = 6
    static let inventory = (dinghies: 7, longboats: 2)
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

    static let all: [Cell] = (0..<Board.size).flatMap { r in (0..<Board.size).map { Cell(row: r, col: $0) } }
}

/// A dinghy (one square) or a longboat (two side-by-side squares).
struct Boat: Hashable, Codable {
    let cells: [Cell]

    init(_ cells: Cell...) {
        self.cells = cells.sorted()
    }

    var isLong: Bool { cells.count == 2 }
    var isVertical: Bool { isLong && cells[0].col == cells[1].col }

    func touches(_ other: Boat) -> Bool {
        cells.contains { a in other.cells.contains { a == $0 || a.touches($0) } }
    }

    func isBeside(_ buoy: Cell) -> Bool { cells.contains { $0.isBeside(buoy) } }
}

struct Level: Identifiable {
    let number: Int
    let buoys: Set<Cell>
    let solution: Set<Boat>
    let rowCounts: [Int]
    let colCounts: [Int]

    var id: Int { number }
    var dinghies: Int { solution.filter { !$0.isLong }.count }
    var longboats: Int { solution.filter(\.isLong).count }

    /// `solution` rows use "O" for a buoy, "1" for a dinghy, and a pair of
    /// matching letters ("A", "B") for a longboat.
    init(number: Int, solution rows: [String]) {
        precondition(rows.count == Board.size && rows.allSatisfy { $0.count == Board.size })
        var buoys = Set<Cell>()
        var boats = Set<Boat>()
        var longboats = [Character: [Cell]]()
        for (r, row) in rows.enumerated() {
            for (c, ch) in row.enumerated() {
                let cell = Cell(row: r, col: c)
                switch ch {
                case "O": buoys.insert(cell)
                case "1": boats.insert(Boat(cell))
                case ".": break
                default: longboats[ch, default: []].append(cell)
                }
            }
        }
        for cells in longboats.values {
            precondition(cells.count == 2 && cells[0].isBeside(cells[1]))
            boats.insert(Boat(cells[0], cells[1]))
        }
        self.number = number
        self.buoys = buoys
        self.solution = boats
        (rowCounts, colCounts) = Solver.counts(boats)
    }
}

enum Solver {
    /// Squares covered by boats in each row and in each column.
    static func counts(_ boats: Set<Boat>) -> (rows: [Int], cols: [Int]) {
        var rows = Array(repeating: 0, count: Board.size), cols = rows
        for cell in boats.flatMap(\.cells) {
            rows[cell.row] += 1
            cols[cell.col] += 1
        }
        return (rows, cols)
    }

    /// True when `boats` follow every rule for `level`, including its row and column counts.
    static func isSolved(_ level: Level, boats: Set<Boat>) -> Bool {
        let covered = counts(boats)
        guard covered.rows == level.rowCounts, covered.cols == level.colCounts,
              boats.filter({ !$0.isLong }).count == level.dinghies,
              boats.filter(\.isLong).count == level.longboats,
              boats.allSatisfy({ $0.cells.allSatisfy { $0.isOnBoard && !level.buoys.contains($0) } }),
              touchingBoats(boats).isEmpty else { return false }
        return canPair(buoys: level.buoys.sorted(), boats: Array(boats))
    }

    /// Boats that touch another boat.
    static func touchingBoats(_ boats: Set<Boat>) -> Set<Boat> {
        var bad = Set<Boat>()
        for a in boats { for b in boats where a != b && a.touches(b) { bad.insert(a) } }
        return bad
    }

    /// Whether each buoy can be paired with its own boat beside it.
    static func canPair(buoys: [Cell], boats: [Boat]) -> Bool {
        guard buoys.count == boats.count else { return false }
        var used = Array(repeating: false, count: boats.count)
        func assign(_ i: Int) -> Bool {
            if i == buoys.count { return true }
            for (b, boat) in boats.enumerated() where !used[b] && boat.isBeside(buoys[i]) {
                used[b] = true
                if assign(i + 1) { return true }
                used[b] = false
            }
            return false
        }
        return assign(0)
    }

    /// Distinct boat sets that solve the level's buoys and kit and match its row and
    /// column counts, up to `limit`.
    static func solutions(_ level: Level, limit: Int = 2) -> [Set<Boat>] {
        let buoys = level.buoys.sorted()
        var claimed = Array(repeating: false, count: buoys.count)
        var boats = Set<Boat>()
        var found = Set<Set<Boat>>()

        func free(_ cell: Cell) -> Bool {
            !level.buoys.contains(cell) && !boats.contains { $0.cells.contains { $0 == cell || $0.touches(cell) } }
        }

        func fitsCounts(_ boat: Boat) -> Bool {
            let cells = boats.flatMap(\.cells) + boat.cells
            return boat.cells.allSatisfy { cell in
                cells.filter { $0.row == cell.row }.count <= level.rowCounts[cell.row]
                    && cells.filter { $0.col == cell.col }.count <= level.colCounts[cell.col]
            }
        }

        func search(_ dinghies: Int, _ longboats: Int) {
            guard found.count < limit else { return }
            guard let i = claimed.firstIndex(of: false) else {
                // Every boat is placed, and none overfills a row or column, so the
                // square totals match and each count is met exactly.
                found.insert(boats)
                return
            }
            claimed[i] = true
            var options = Set<Boat>()
            for cell in buoys[i].orthogonalNeighbors where free(cell) {
                if dinghies > 0 { options.insert(Boat(cell)) }
                if longboats > 0 {
                    for other in cell.orthogonalNeighbors where free(other) { options.insert(Boat(cell, other)) }
                }
            }
            for boat in options where fitsCounts(boat) {
                boats.insert(boat)
                search(dinghies - (boat.isLong ? 0 : 1), longboats - (boat.isLong ? 1 : 0))
                boats.remove(boat)
            }
            claimed[i] = false
        }

        search(level.dinghies, level.longboats)
        return Array(found)
    }
}
