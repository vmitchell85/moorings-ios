import SwiftUI

struct GameView: View {
    @Environment(ProgressStore.self) private var progress
    @AppStorage("showCounts") private var showCounts = true
    @AppStorage("showMistakes") private var showMistakes = true
    @State private var game: Game?
    @State private var showSettings = false
    let level: Level
    @Binding var path: [Int]

    var body: some View {
        ZStack {
            SnowBackground()
            if let game {
                content(game)
            }
        }
        .animation(.spring(duration: 0.4), value: game?.isSolved)
        .navigationTitle("Level \(level.number)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button { showSettings = true } label: { Image(systemName: "gearshape") }
                .accessibilityLabel("Settings")
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .onAppear {
            if game == nil {
                let game = Game(level: level, progress: progress)
                #if DEBUG
                game.applyDemo(UserDefaults.standard.string(forKey: "demo"))
                #endif
                self.game = game
            }
        }
    }

    private func content(_ game: Game) -> some View {
        VStack(spacing: 16) {
            PieceTray(game: game)
            BoardView(game: game, showCounts: showCounts, showMistakes: showMistakes)
            if game.isSolved {
                WinCard(isLast: level.number == Levels.all.count) {
                    path = [level.number + 1]
                } onLevels: {
                    path = []
                }
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            } else {
                Text(hint(game))
                    .font(.footnote)
                    .foregroundStyle(Theme.frost.opacity(0.75))
                    .frame(height: 18)
                buttons(game)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func buttons(_ game: Game) -> some View {
        HStack(spacing: 14) {
            Button { game.undo() } label: { Label("Undo", systemImage: "arrow.uturn.backward") }
                .buttonStyle(FestiveButtonStyle(color: Theme.pine))
                .disabled(!game.canUndo)
                .opacity(game.canUndo ? 1 : 0.5)
            Button { game.reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                .buttonStyle(FestiveButtonStyle())
                .disabled(game.board.isEmpty)
                .opacity(game.board.isEmpty ? 0.5 : 1)
        }
    }

    private func hint(_ game: Game) -> String {
        switch game.tool {
        case .single: "Tap a square to place a star. Tap a star to remove it."
        case .double: game.pendingDouble == nil ? "Tap two side-by-side squares for a double star."
                                                : "Now tap a square beside the glowing one."
        case .dot: "Tap squares to mark them empty."
        }
    }
}

/// The level's pieces, which double as the tool picker.
private struct PieceTray: View {
    let game: Game

    var body: some View {
        HStack(spacing: 10) {
            item(.single, placed: game.placedSingles, total: game.level.singles, label: "Single stars") {
                StarGlyph(size: 26)
            }
            if game.level.doubles > 0 {
                item(.double, placed: game.placedDoubles, total: game.level.doubles, label: "Double stars") {
                    DoubleStarGlyph(size: 16)
                }
            }
            item(.dot, placed: nil, total: nil, label: "Dot") {
                Circle().fill(Theme.frost.opacity(0.8)).frame(width: 10, height: 10).frame(width: 26, height: 26)
            }
        }
    }

    private func item(_ tool: Tool, placed: Int?, total: Int?, label: String,
                      @ViewBuilder glyph: () -> some View) -> some View {
        let selected = game.tool == tool
        return Button { game.tool = tool } label: {
            HStack(spacing: 8) {
                glyph()
                if let placed, let total {
                    Text("\(placed)/\(total)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(placed > total ? Theme.berry : placed == total ? Theme.gold : Theme.snow)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Capsule().fill(selected ? .white.opacity(0.2) : .white.opacity(0.07)))
            .overlay(Capsule().strokeBorder(selected ? Theme.gold : .white.opacity(0.12), lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(total.map { "\(label), \(placed ?? 0) of \($0) placed" } ?? label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct BoardView: View {
    let game: Game
    let showCounts: Bool
    let showMistakes: Bool
    private let gap: CGFloat = 4
    /// Padding inside the board's frame; the counts use it to line up with the cells.
    private let inset: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let labels: CGFloat = showCounts ? 28 : 0
            let side = min(geo.size.width - labels, geo.size.height - labels)
            let cell = (side - 2 * inset - gap * CGFloat(Board.size - 1)) / CGFloat(Board.size)
            VStack(spacing: gap) {
                if showCounts {
                    HStack(spacing: gap) {
                        Color.clear.frame(width: labels - gap, height: labels - gap)
                        HStack(spacing: gap) {
                            ForEach(0..<Board.size, id: \.self) { c in
                                CountChip(target: game.level.colCounts[c], covered: game.coveredInColumn(c))
                                    .frame(width: cell, height: labels - gap)
                            }
                        }
                        .padding(.horizontal, inset)
                    }
                }
                HStack(spacing: gap) {
                    if showCounts {
                        VStack(spacing: gap) {
                            ForEach(0..<Board.size, id: \.self) { r in
                                CountChip(target: game.level.rowCounts[r], covered: game.coveredInRow(r))
                                    .frame(width: labels - gap, height: cell)
                            }
                        }
                        .padding(.vertical, inset)
                    }
                    grid(cell: cell)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func grid(cell: CGFloat) -> some View {
        let conflicts = showMistakes ? game.conflicts : []
        return VStack(spacing: gap) {
            ForEach(0..<Board.size, id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(0..<Board.size, id: \.self) { c in
                        let pos = Cell(row: r, col: c)
                        let piece = game.board.piece(at: pos)
                        CellView(isTree: game.level.trees.contains(pos), piece: piece,
                                 hasDot: game.board.dots.contains(pos), isPending: game.pendingDouble == pos,
                                 isConflict: piece.map(conflicts.contains) ?? false, size: cell)
                            .onTapGesture { withAnimation(.spring(duration: 0.25)) { game.tap(pos) } }
                            .accessibilityIdentifier("cell-\(r)-\(c)")
                    }
                }
            }
        }
        .padding(inset)
        .overlay(alignment: .topLeading) {
            // Each double star is one tile spanning its two cells.
            ForEach(Array(game.board.pieces.filter(\.isDouble)), id: \.self) { piece in
                let first = piece.cells[0], vertical = piece.cells[0].col == piece.cells[1].col
                let color = conflicts.contains(piece) ? Theme.berry : Theme.gold
                RoundedRectangle(cornerRadius: cell * 0.22)
                    .strokeBorder(color, lineWidth: 3)
                    .background {
                        // Bridge the gap between the two cells so the piece reads as one tile.
                        Rectangle().fill(color)
                            .frame(width: vertical ? cell * 0.6 : gap, height: vertical ? gap : cell * 0.6)
                    }
                    .frame(width: vertical ? cell : 2 * cell + gap, height: vertical ? 2 * cell + gap : cell)
                    .offset(x: inset + CGFloat(first.col) * (cell + gap), y: inset + CGFloat(first.row) * (cell + gap))
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.berry.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.gold.opacity(0.7), lineWidth: 2))
    }
}

private struct CellView: View {
    let isTree: Bool
    let piece: Piece?
    let hasDot: Bool
    let isPending: Bool
    let isConflict: Bool
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.18)
                .fill(isConflict ? Color(red: 1, green: 0.84, blue: 0.84)
                      : piece?.isDouble == true ? Color(red: 1, green: 0.95, blue: 0.82)
                      : isTree ? Theme.frost : Theme.snow)
            if isPending {
                RoundedRectangle(cornerRadius: size * 0.18)
                    .strokeBorder(Theme.gold, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                StarGlyph(size: size * 0.6, color: Theme.gold.opacity(0.5))
            }
            if isTree {
                TreeGlyph(size: size)
            } else if piece != nil {
                StarGlyph(size: size * 0.9, color: isConflict ? Theme.berry : Theme.gold)
                    .transition(.scale)
            } else if hasDot {
                Circle().fill(Color.gray.opacity(0.55)).frame(width: size * 0.18)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .accessibilityLabel(isTree ? "Tree" : piece?.isDouble == true ? "Double star" : piece != nil ? "Star"
                            : hasDot ? "Dot" : "Empty")
    }
}

private struct CountChip: View {
    let target: Int
    let covered: Int

    var body: some View {
        Text("\(target)")
            .font(.subheadline.weight(.bold).monospacedDigit())
            .foregroundStyle(covered > target ? Theme.berry : covered == target ? Theme.night : Theme.snow)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(covered > target ? Theme.snow : covered == target ? Theme.gold : .white.opacity(0.12))
            )
    }
}

private struct WinCard: View {
    let isLast: Bool
    let onNext: () -> Void
    let onLevels: () -> Void
    @State private var glow = false

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(0..<3) { i in
                    StarGlyph(size: i == 1 ? 52 : 38)
                        .rotationEffect(.degrees(glow ? 12 : -12))
                        .animation(.easeInOut(duration: 0.9).repeatForever().delay(Double(i) * 0.15), value: glow)
                }
            }
            Text(isLast ? "All trees topped!" : "Level solved!")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
            Text(isLast ? "Merry Christmas! You solved every level." : "Every tree has its star.")
                .font(.subheadline)
                .foregroundStyle(Theme.frost.opacity(0.85))
            HStack(spacing: 12) {
                Button("Levels", action: onLevels).buttonStyle(FestiveButtonStyle(color: Theme.pine))
                if !isLast {
                    Button("Next Level", action: onNext).buttonStyle(FestiveButtonStyle())
                }
            }
            .padding(.top, 4)
        }
        .foregroundStyle(Theme.snow)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(RoundedRectangle(cornerRadius: 26).fill(Theme.night.opacity(0.95)))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Theme.gold, lineWidth: 2))
        .shadow(color: Theme.gold.opacity(0.35), radius: 24)
        .onAppear { glow = true }
    }
}
