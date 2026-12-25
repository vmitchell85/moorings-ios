import Foundation

/// The levels, loaded from levels.json, which tools/generate_levels.py writes.
/// The web version loads the same file. Every level has exactly one solution
/// under the rules in Puzzle.swift, given its row and column counts.
enum Levels {
    static let all: [Level] = {
        let url = Bundle.main.url(forResource: "levels", withExtension: "json")!
        let file = try! JSONDecoder().decode(LevelFile.self, from: Data(contentsOf: url))
        return file.levels.map { Level(number: $0.number, solution: $0.solution) }
    }()

    /// Levels come in chapters of 25. Each theme names them; see themes.json.
    static let chapterSize = 25

    static func chapters(named names: [String]) -> [Chapter] {
        stride(from: 0, to: all.count, by: chapterSize).map { start in
            let index = start / chapterSize
            return Chapter(index: index,
                           name: index < names.count ? names[index] : "Chapter \(index + 1)",
                           levels: Array(all[start..<min(start + chapterSize, all.count)]))
        }
    }
}

struct Chapter: Identifiable {
    let index: Int
    let name: String
    let levels: [Level]
    var id: Int { index }
}

/// The shape of levels.json; see tools/generate_levels.py for every field.
struct LevelFile: Decodable {
    struct Entry: Decodable {
        let number: Int
        let solution: [String]
        let rowCounts: [Int]
        let colCounts: [Int]
        let dinghies: Int
        let longboats: Int
        let difficulty: Double
    }
    let levels: [Entry]
}
