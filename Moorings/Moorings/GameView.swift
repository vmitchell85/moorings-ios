import SwiftUI

struct GameView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(GameSession.self) private var session
    @AppStorage("showMistakes") private var showMistakes = true
    @State private var game: Game?
    @State private var showSettings = false
    let level: Level
    /// Opens the next level; nil on the last one.
    let onNext: (() -> Void)?
    let onLevels: () -> Void

    var body: some View {
        ZStack {
            WaterBackground()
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
                    .foregroundStyle(Theme.water.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
                buttons(game)
            }
        }
    }

    private func buttons(_ game: Game) -> some View {
        HStack(spacing: 14) {
            Button { game.undo() } label: { Label("Undo", systemImage: "arrow.uturn.backward") }
                .buttonStyle(HarborButtonStyle())
                .disabled(!game.canUndo)
                .opacity(game.canUndo ? 1 : 0.5)
            Button { game.reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                .buttonStyle(HarborButtonStyle(color: Theme.coral))
                .disabled(game.board.isEmpty)
                .opacity(game.board.isEmpty ? 0.5 : 1)
        }
    }

    private func hint(_ game: Game) -> String {
        switch game.tool {
        case .dinghy: "Tap a square to moor a dinghy. Tap a boat to remove it."
        case .longboat: game.pendingLongboat == nil ? "Tap two side-by-side squares for a longboat."
                                                    : "Now tap a square beside the marked one."
        case .dot: "Tap squares to mark them empty."
        }
    }
}

/// The level's boats, which double as the tool picker.
private struct Dock: View {
    let game: Game
    let vertical: Bool

    var body: some View {
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                              : AnyLayout(HStackLayout(spacing: 10))
        layout {
            item(.dinghy, placed: game.placedDinghies, total: game.level.dinghies, label: "Dinghies") {
                BoatGlyph(width: 16, length: 26)
            }
            if game.level.longboats > 0 {
                item(.longboat, placed: game.placedLongboats, total: game.level.longboats, label: "Longboats") {
                    BoatGlyph(width: 15, length: 40, horizontal: true, seats: 3)
                }
            }
            item(.dot, placed: nil, total: nil, label: "Dot") {
                HStack(spacing: 8) {
                    Circle().fill(Theme.water.opacity(0.8)).frame(width: 10, height: 10).frame(width: 26, height: 26)
                    if vertical {
                        Text("Mark empty").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.foam)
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
                        .foregroundStyle(placed > total ? Theme.coral : placed == total ? Theme.amber : Theme.foam)
                }
            }
            .padding(.horizontal, 14)
            .frame(minWidth: vertical ? 150 : nil, alignment: .leading)
            .frame(height: 44)
            .background(Capsule().fill(selected ? .white.opacity(0.2) : .white.opacity(0.07)))
            .overlay(Capsule().strokeBorder(selected ? Theme.amber : .white.opacity(0.12), lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(total.map { "\(label), \(placed ?? 0) of \($0) placed" } ?? label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct BoardView: View {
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
                        CellView(isBuoy: game.level.buoys.contains(pos), boat: boat,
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
            // Each longboat is one hull spanning its two squares.
            ForEach(Array(game.board.boats.filter(\.isLong)), id: \.self) { boat in
                let first = boat.cells[0], vertical = boat.isVertical
                let span = 2 * cell + gap
                BoatGlyph(width: cell * 0.62, length: span - cell * 0.14, horizontal: !vertical, seats: 3,
                          hull: conflicts.contains(boat) ? Theme.coral : Theme.amber)
                    .frame(width: vertical ? cell : span, height: vertical ? span : cell)
                    .offset(x: inset + CGFloat(first.col) * (cell + gap), y: inset + CGFloat(first.row) * (cell + gap))
                    .allowsHitTesting(false)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.deep))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.teal, lineWidth: 2))
    }
}

private struct CellView: View {
    let isBuoy: Bool
    let boat: Boat?
    let hasDot: Bool
    let isPending: Bool
    let isConflict: Bool
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.18)
                .fill(isConflict ? Color(red: 1, green: 0.85, blue: 0.82) : isBuoy ? Theme.shallows : Theme.water)
            if isPending {
                RoundedRectangle(cornerRadius: size * 0.18)
                    .strokeBorder(Theme.amber, style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
                BoatGlyph(width: size * 0.36, length: size * 0.6, hull: Theme.amber.opacity(0.45))
            }
            if isBuoy {
                BuoyGlyph(size: size)
            } else if let boat, !boat.isLong {
                BoatGlyph(width: size * 0.56, length: size * 0.86, hull: isConflict ? Theme.coral : Theme.amber)
                    .transition(.scale)
            } else if boat == nil, hasDot {
                Circle().fill(Theme.teal.opacity(0.6)).frame(width: size * 0.18)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .accessibilityLabel(isBuoy ? "Buoy" : boat?.isLong == true ? "Longboat" : boat != nil ? "Dinghy"
                            : hasDot ? "Dot" : "Empty")
    }
}

private struct CountChip: View {
    let target: Int
    let covered: Int

    var body: some View {
        Text("\(target)")
            .font(.subheadline.weight(.bold).monospacedDigit())
            .foregroundStyle(covered > target ? .white : covered == target ? Theme.navy : Theme.foam)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(covered > target ? Theme.coral : covered == target ? Theme.amber : .white.opacity(0.12))
            )
    }
}

private struct WinCard: View {
    let isLast: Bool
    let onNext: () -> Void
    let onLevels: () -> Void
    @State private var bob = false

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ForEach(0..<3) { i in
                    BoatGlyph(width: 22, length: i == 1 ? 46 : 36, seats: i == 1 ? 2 : 1)
                        .offset(y: bob ? -4 : 4)
                        .rotationEffect(.degrees(bob ? 6 : -6))
                        .animation(.easeInOut(duration: 1.1).repeatForever().delay(Double(i) * 0.2), value: bob)
                }
            }
            Text(isLast ? "Harbor complete!" : "All moored!")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
            Text(isLast ? "You solved every level." : "Every buoy has its boat.")
                .font(.subheadline)
                .foregroundStyle(Theme.water.opacity(0.85))
            HStack(spacing: 12) {
                Button("Levels", action: onLevels).buttonStyle(HarborButtonStyle())
                if !isLast {
                    Button("Next Level", action: onNext).buttonStyle(HarborButtonStyle(color: Theme.coral))
                }
            }
            .padding(.top, 4)
        }
        .foregroundStyle(Theme.foam)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(RoundedRectangle(cornerRadius: 26).fill(Theme.navy.opacity(0.95)))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Theme.amber, lineWidth: 2))
        .shadow(color: Theme.amber.opacity(0.3), radius: 24)
        .onAppear { bob = true }
    }
}
