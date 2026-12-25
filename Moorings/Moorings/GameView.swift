import SwiftUI

struct GameView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(GameSession.self) private var session
    @Environment(\.skin) private var skin
    @Environment(\.horizontalSizeClass) private var sizeClass
    @AppStorage("showMistakes") private var showMistakes = true
    @State private var game: Game?
    @State private var showSettings = false
    let level: Level
    /// Opens the next level; nil on the last one.
    let onNext: (() -> Void)?
    let onLevels: () -> Void

    var body: some View {
        ZStack {
            ThemeBackground()
            if let game {
                GeometryReader { geo in
                    content(game, in: geo.size)
                }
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
            if game == nil { game = session.game(for: level, progress: progress) }
        }
    }

    /// Wide spaces (landscape, iPad, an unfolded phone) put the board on the left and the
    /// dock and controls in a column beside it; tall ones stack them under the board.
    @ViewBuilder
    private func content(_ game: Game, in size: CGSize) -> some View {
        let panel: CGFloat = 280, padding: CGFloat = 16
        if size.width - panel - 3 * padding >= size.height * 0.85 {
            let side = min(size.height - 2 * padding, size.width - panel - 3 * padding, 720)
            HStack(alignment: .center, spacing: padding) {
                BoardView(game: game, showMistakes: showMistakes)
                    .frame(width: side, height: side)
                VStack(spacing: 16) {
                    Dock(game: game, vertical: true)
                    controls(game)
                }
                .frame(width: panel)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if sizeClass == .compact {
            // Phones in portrait: the board on top, and the controls and dock pinned to the
            // bottom edge, in thumb reach. A solved board swaps them for the taller win card,
            // which can shrink the board a little on short phones.
            let side = min(size.width - 2 * padding, size.height - (game.isSolved ? 320 : 250), 640)
            VStack(spacing: 12) {
                BoardView(game: game, showMistakes: showMistakes)
                    .frame(width: max(side, 240), height: max(side, 240))
                Spacer(minLength: 0)
                controls(game)
                    .frame(maxWidth: 520)
                if !game.isSolved {
                    Dock(game: game, vertical: false)
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
        } else {
            // Leave room under the board for the dock, hint, and buttons (or the win card).
            let side = min(size.width - 2 * padding, size.height - 300, 640)
            VStack(spacing: 16) {
                Dock(game: game, vertical: false)
                BoardView(game: game, showMistakes: showMistakes)
                    .frame(width: max(side, 240), height: max(side, 240))
                controls(game)
                    .frame(maxWidth: 520)
                Spacer(minLength: 0)
            }
            .padding(.top, 8)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func controls(_ game: Game) -> some View {
        if game.isSolved {
            WinCard(isLast: onNext == nil, onNext: onNext ?? {}, onLevels: onLevels)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
        } else {
            VStack(spacing: 14) {
                Text(hint(game))
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(skin.palette.mutedText.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                buttons(game)
            }
        }
    }

    private func buttons(_ game: Game) -> some View {
        HStack(spacing: 14) {
            Button { game.undo() } label: { Label("Undo", systemImage: "arrow.uturn.backward") }
                .buttonStyle(PillButtonStyle())
                .disabled(!game.canUndo)
                .opacity(game.canUndo ? 1 : 0.5)
            Button { game.reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                .buttonStyle(PillButtonStyle(color: skin.palette.alert))
                .disabled(game.board.isEmpty)
                .opacity(game.board.isEmpty ? 0.5 : 1)
        }
    }

    private func hint(_ game: Game) -> String {
        let text = skin.text
        return switch game.tool {
        case .dinghy: text.singleHint
        case .longboat: game.pendingLongboat == nil ? text.doubleHint : text.doubleSecondHint
        case .dot: text.markHint
        }
    }
}

/// The level's boats, which double as the tool picker.
private struct Dock: View {
    @Environment(\.skin) private var skin
    let game: Game
    let vertical: Bool

    var body: some View {
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                              : AnyLayout(HStackLayout(spacing: 10))
        layout {
            item(.dinghy, placed: game.placedDinghies, total: game.level.dinghies, label: skin.text.single.many.capitalizedFirst) {
                Piece.single(30)
            }
            if game.level.longboats > 0 {
                item(.longboat, placed: game.placedLongboats, total: game.level.longboats, label: skin.text.double.many.capitalizedFirst) {
                    Piece.double(length: 48, thickness: 24)
                }
            }
            item(.dot, placed: nil, total: nil, label: "Dot") {
                HStack(spacing: 8) {
                    Circle().fill(skin.palette.text.opacity(0.7)).frame(width: 10, height: 10).frame(width: 26, height: 26)
                    if vertical {
                        Text("Mark empty").font(.subheadline.weight(.semibold)).foregroundStyle(skin.palette.text)
                    }
                }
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
                        .foregroundStyle(placed > total ? skin.palette.alert : placed == total ? skin.palette.emphasis : skin.palette.text)
                }
            }
            .padding(.horizontal, 14)
            .frame(minWidth: vertical ? 150 : nil, alignment: .leading)
            .frame(height: 44)
            .background(Capsule().fill(skin.palette.text.opacity(selected ? 0.2 : 0.07)))
            .overlay(Capsule().strokeBorder(selected ? skin.palette.accent : skin.palette.text.opacity(0.12), lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(total.map { "\(label), \(placed ?? 0) of \($0) placed" } ?? label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct BoardView: View {
    @Environment(\.skin) private var skin
    let game: Game
    let showMistakes: Bool
    private let gap: CGFloat = 4
    /// Padding inside the board's frame; the counts use it to line up with the squares.
    private let inset: CGFloat = 8
    private let labels: CGFloat = 28

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width - labels, geo.size.height - labels)
            let cell = (side - 2 * inset - gap * CGFloat(Board.size - 1)) / CGFloat(Board.size)
            let covered = game.coveredCounts
            VStack(spacing: gap) {
                HStack(spacing: gap) {
                    Color.clear.frame(width: labels - gap, height: labels - gap)
                    HStack(spacing: gap) {
                        ForEach(0..<Board.size, id: \.self) { c in
                            CountChip(target: game.level.colCounts[c], covered: covered.cols[c])
                                .frame(width: cell, height: labels - gap)
                        }
                    }
                    .padding(.horizontal, inset)
                }
                HStack(spacing: gap) {
                    VStack(spacing: gap) {
                        ForEach(0..<Board.size, id: \.self) { r in
                            CountChip(target: game.level.rowCounts[r], covered: covered.rows[r])
                                .frame(width: labels - gap, height: cell)
                        }
                    }
                    .padding(.vertical, inset)
                    grid(cell: cell)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func grid(cell: CGFloat) -> some View {
        let conflicts = showMistakes ? game.conflicts : []
        return VStack(spacing: gap) {
            ForEach(0..<Board.size, id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(0..<Board.size, id: \.self) { c in
                        let pos = Cell(row: r, col: c)
                        let boat = game.board.boat(at: pos)
                        CellView(cell: pos, isBuoy: game.level.buoys.contains(pos), boat: boat,
                                 hasDot: game.board.dots.contains(pos), isPending: game.pendingLongboat == pos,
                                 isConflict: boat.map(conflicts.contains) ?? false, size: cell)
                            .onTapGesture { withAnimation(.spring(duration: 0.25)) { game.tap(pos) } }
                            .accessibilityIdentifier("cell-\(r)-\(c)")
                    }
                }
            }
        }
        .padding(inset)
        .overlay(alignment: .topLeading) {
            // Each longboat is one piece spanning its two squares. The ZStack keeps every piece
            // pinned to the top-left before its offset; the overlay alone centers them in a shared box.
            ZStack(alignment: .topLeading) {
                ForEach(Array(game.board.boats.filter(\.isLong)), id: \.self) { boat in
                    let first = boat.cells[0], vertical = boat.isVertical
                    let span = 2 * cell + gap
                    Piece.double(length: span, thickness: cell, vertical: vertical,
                                 variant: variant(first), mistake: conflicts.contains(boat))
                        .accessibilityElement()
                        .accessibilityLabel(skin.text.double.one.capitalizedFirst)
                        .accessibilityAddTraits(.isImage)
                        .accessibilityIdentifier("double-\(first.row)-\(first.col)-\(vertical ? "down" : "across")")
                        .offset(x: inset + CGFloat(first.col) * (cell + gap), y: inset + CGFloat(first.row) * (cell + gap))
                        .allowsHitTesting(false)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 16).fill(skin.palette.board))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(skin.palette.frame, lineWidth: 2))
    }
}

/// Themes that vary piece colors pick one per square from this, so a piece keeps its color.
private func variant(_ cell: Cell) -> Int { (cell.row + 2 * cell.col) % 3 }

private struct CellView: View {
    @Environment(\.skin) private var skin
    let cell: Cell
    let isBuoy: Bool
    let boat: Boat?
    let hasDot: Bool
    let isPending: Bool
    let isConflict: Bool
    let size: CGFloat

    var body: some View {
        let palette = skin.palette, art = skin.art
        let shape = RoundedRectangle(cornerRadius: size * 0.18)
        ZStack {
            shape.fill(isConflict ? palette.mistakeCell : isBuoy ? palette.fixedCell
                       : art.cellColor(row: cell.row, col: cell.col, palette: palette))
            Canvas { gc, canvasSize in art.drawCell(&gc, Pen(canvasSize), row: cell.row, col: cell.col) }
                .clipShape(shape)
            if isPending {
                shape.strokeBorder(palette.accent, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                Piece.single(size * 0.7).opacity(0.45)
            }
            if isBuoy {
                Piece.fixed(size)
            } else if let boat, !boat.isLong {
                Piece.single(size, variant: variant(cell), mistake: isConflict)
                    .transition(.scale)
            } else if boat == nil, hasDot {
                Circle().fill(palette.mark).frame(width: size * 0.18)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .accessibilityLabel(isBuoy ? skin.text.fixed.one.capitalizedFirst
                            : boat?.isLong == true ? skin.text.double.one.capitalizedFirst
                            : boat != nil ? skin.text.single.one.capitalizedFirst : hasDot ? "Dot" : "Empty")
    }
}

private struct CountChip: View {
    @Environment(\.skin) private var skin
    let target: Int
    let covered: Int

    var body: some View {
        Text("\(target)")
            .font(.subheadline.weight(.bold).monospacedDigit())
            .foregroundStyle(covered > target ? .white : covered == target ? skin.palette.onAccent : skin.palette.text)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(covered > target ? skin.palette.alert : covered == target ? skin.palette.accent
                          : skin.palette.text.opacity(0.12))
            )
    }
}

private struct WinCard: View {
    @Environment(\.skin) private var skin
    let isLast: Bool
    let onNext: () -> Void
    let onLevels: () -> Void
    @State private var bob = false

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ForEach(0..<3) { i in
                    Group {
                        if i == 1 {
                            Piece.double(length: 56, thickness: 28, vertical: true, variant: 1)
                        } else {
                            Piece.single(40, variant: i)
                        }
                    }
                    .offset(y: bob ? -4 : 4)
                    .rotationEffect(.degrees(bob ? 6 : -6))
                    .animation(.easeInOut(duration: 1.1).repeatForever().delay(Double(i) * 0.2), value: bob)
                }
            }
            Text(isLast ? skin.text.lastTitle : skin.text.winTitle)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .multilineTextAlignment(.center)
            Text(isLast ? skin.text.lastDetail : skin.text.winDetail)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(skin.palette.mutedText.opacity(0.9))
            HStack(spacing: 12) {
                Button("Levels", action: onLevels).buttonStyle(PillButtonStyle())
                if !isLast {
                    Button("Next Level", action: onNext).buttonStyle(PillButtonStyle(color: skin.palette.alert))
                }
            }
            .padding(.top, 4)
        }
        .foregroundStyle(skin.palette.text)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 12)
        .background(RoundedRectangle(cornerRadius: 26).fill(skin.palette.card.opacity(0.95)))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(skin.palette.accent, lineWidth: 2))
        .shadow(color: skin.palette.accent.opacity(0.3), radius: 24)
        .onAppear { bob = true }
    }
}
