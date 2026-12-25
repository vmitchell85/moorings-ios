import SwiftUI

// MARK: - Themes

/// One look for the game. Every theme plays the same levels under the same rules and
/// shares progress; only the colors, drawings, and wording change.
///
/// To add a theme:
/// 1. Add its wording to themes.json. The web version reads the same file.
/// 2. Write a `Palette` and a `ThemeArt` in a new file under Themes/.
/// 3. List it in `Themes.all`.
struct Skin: Identifiable {
    let text: ThemeText
    let palette: Palette
    let art: any ThemeArt
    var id: String { text.id }

    init(_ id: String, palette: Palette, art: any ThemeArt) {
        guard let text = ThemeText.all[id] else { fatalError("themes.json has no theme \"\(id)\"") }
        self.text = text
        self.palette = palette
        self.art = art
    }
}

enum Themes {
    static let all: [Skin] = [
        Skin("moorings", palette: .moorings, art: MooringsArt()),
        Skin("parked", palette: .parked, art: ParkedArt()),
        Skin("scoops", palette: .scoops, art: ScoopsArt()),
        Skin("campsite", palette: .campsite, art: CampsiteArt()),
        Skin("spacedock", palette: .spaceDock, art: SpaceDockArt()),
        Skin("garden", palette: .garden, art: GardenArt()),
        Skin("pets", palette: .pets, art: PetsArt()),
        Skin("picnic", palette: .picnic, art: PicnicArt()),
        Skin("holiday", palette: .holiday, art: HolidayArt()),
    ]

    /// The `@AppStorage` key that remembers the chosen theme between launches.
    static let storageKey = "theme"
    static let defaultID = ThemeText.file.default

    static func named(_ id: String) -> Skin {
        all.first { $0.id == id } ?? all.first { $0.id == defaultID }!
    }
}

private struct SkinKey: EnvironmentKey {
    static let defaultValue = Themes.named(Themes.defaultID)
}

extension EnvironmentValues {
    var skin: Skin {
        get { self[SkinKey.self] }
        set { self[SkinKey.self] = newValue }
    }
}

// MARK: - Wording

/// A theme's wording from themes.json, which the web version shares. Each piece has a
/// singular and plural name; `piece` is the general word for any single or double, and
/// `verb` fills "Tap a square to ___ a dinghy". The longer sentences are built here.
struct ThemeText: Decodable {
    struct Noun: Decodable {
        let one: String
        let many: String
    }

    let id: String
    let name: String
    let title: String
    let tagline: String
    let verb: String
    let fixed: Noun
    let single: Noun
    let double: Noun
    let piece: Noun
    let win: [String]
    let last: [String]
    let chapters: [String]

    struct File: Decodable {
        let version: Int
        let `default`: String
        let themes: [ThemeText]
    }

    static let file: File = {
        let url = Bundle.main.url(forResource: "themes", withExtension: "json")!
        return try! JSONDecoder().decode(File.self, from: Data(contentsOf: url))
    }()

    static let all = Dictionary(uniqueKeysWithValues: file.themes.map { ($0.id, $0) })

    var winTitle: String { win[0] }
    var winDetail: String { win[1] }
    var lastTitle: String { last[0] }
    var lastDetail: String { last[1] }

    var singleHint: String { "Tap a square to \(verb) \(a(single.one)). Tap \(a(piece.one)) to remove it." }
    var doubleHint: String { "Tap two side-by-side squares for \(a(double.one))." }
    var doubleSecondHint: String { "Now tap a square beside the marked one." }
    var markHint: String { "Tap squares to mark them empty." }
    var mistakesNote: String {
        "Marks \(piece.many) that touch another \(piece.one) or have no \(fixed.one) beside them."
    }

    var rules: (fixed: String, single: String, double: String, spacing: String, counts: String, controls: String) {
        ("Every \(fixed.one) gets its own \(piece.one), directly above, below, left, or right of it.",
         "\(a(single.one).capitalizedFirst) covers one square.",
         "\(a(double.one).capitalizedFirst) covers two side-by-side squares, across or down. Only one of them needs to touch its \(fixed.one).",
         "\(piece.many.capitalizedFirst) never touch each other, not even at the corners.",
         "The numbers beside each row and column count the squares covered by \(piece.many) there. \(a(double.one).capitalizedFirst) counts once for each square.",
         "Pick \(a(piece.one)) from the dock, then tap a square to \(verb) it. \(a(double.one).capitalizedFirst) takes two taps on side-by-side squares. Tap \(a(piece.one)) to remove it. Use dots to mark squares you know are empty.")
    }

    private func a(_ noun: String) -> String {
        ("aeiou".contains(noun.prefix(1)) ? "an " : "a ") + noun
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

// MARK: - Colors

/// The colors a theme gives the screens around its drawings. Every theme fills every role.
struct Palette {
    var scheme: ColorScheme
    /// Main text, and the base for translucent fills on the background.
    var text: Color
    var mutedText: Color
    /// Opaque panels: chapter headers and the win card.
    var card: Color
    /// The board's backing and solved level tiles.
    var board: Color
    var frame: Color
    var cell: Color
    var fixedCell: Color
    var mistakeCell: Color
    /// The dot that marks a square empty.
    var mark: Color
    /// Highlights: satisfied counts, the next level, the selected tool.
    var accent: Color
    var onAccent: Color
    var button: Color
    var onButton: Color
    /// Overfull counts, Reset, and Next Level.
    var alert: Color
    /// Accent-colored text, for light themes whose accent is too pale to read as text.
    var accentText: Color? = nil

    var emphasis: Color { accentText ?? accent }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

// MARK: - Drawings

/// What a theme draws. Each piece is drawn into a Canvas through a `Pen`, whose
/// coordinates run 0...1 across the piece's frame.
protocol ThemeArt {
    var backgroundColors: [Color] { get }
    /// Whether `drawBackground` changes with time, for drifting snow, stars, and so on.
    var backgroundMoves: Bool { get }
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time: Double)

    /// The fixed piece, filling a square.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen)
    /// A one-square piece, filling a square.
    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look)
    /// A two-square piece, drawn upright: the long side runs down, front at the top.
    /// The frame covers both squares and the gap between them.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look)

    func cellColor(row: Int, col: Int, palette: Palette) -> Color
    /// Paint on a square, under any piece.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int)
    /// Whether mistakes animate (flashing hazards, flickering smoke).
    var mistakesMove: Bool { get }
}

extension ThemeArt {
    var backgroundMoves: Bool { false }
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time: Double) {}
    func cellColor(row: Int, col: Int, palette: Palette) -> Color { palette.cell }
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {}
    var mistakesMove: Bool { false }
}

/// How to draw one placed piece.
struct Look {
    /// A small number that stays the same for a square, for themes that vary colors.
    var variant = 0
    var mistake = false
    var time: Double = 0
}

/// Unit-coordinate drawing helpers: x runs 0...1 across, y runs 0...1 down. Radii and
/// line widths are fractions of the width.
struct Pen {
    let w: CGFloat
    let h: CGFloat

    init(_ size: CGSize) {
        w = size.width
        h = size.height
    }

    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * w, y: y * h) }
    func u(_ fraction: CGFloat) -> CGFloat { fraction * w }
    func rect(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat) -> CGRect {
        CGRect(x: x * w, y: y * h, width: rw * w, height: rh * h)
    }
    func box(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat, r: CGFloat = 0) -> Path {
        Path(roundedRect: rect(x, y, rw, rh), cornerRadius: r * w)
    }
    func oval(_ x: CGFloat, _ y: CGFloat, _ rw: CGFloat, _ rh: CGFloat) -> Path {
        Path(ellipseIn: rect(x, y, rw, rh))
    }
    func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx * w - r * w, y: cy * h - r * w, width: 2 * r * w, height: 2 * r * w))
    }
    func poly(_ points: [(CGFloat, CGFloat)], closed: Bool = true) -> Path {
        var path = Path()
        path.addLines(points.map { pt($0.0, $0.1) })
        if closed { path.closeSubpath() }
        return path
    }
    func star(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, points: Int = 5, inner: CGFloat = 0.45) -> Path {
        var path = Path()
        for i in 0..<(points * 2) {
            let angle = Double(i) * .pi / Double(points) - .pi / 2
            let radius = (i.isMultiple(of: 2) ? r : r * inner) * w
            let point = CGPoint(x: cx * w + radius * cos(angle), y: cy * h + radius * sin(angle))
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
    /// A drop or flame: round at the bottom, pointed at the top.
    func drop(_ cx: CGFloat, _ bottom: CGFloat, width: CGFloat, height: CGFloat) -> Path {
        var path = Path()
        let r = width / 2, ry = r * w / h, top = bottom - height
        path.move(to: pt(cx, top))
        path.addQuadCurve(to: pt(cx + r, bottom - ry), control: pt(cx + r * 0.9, top + height * 0.45))
        path.addCurve(to: pt(cx, bottom), control1: pt(cx + r, bottom - ry * 0.45), control2: pt(cx + r * 0.55, bottom))
        path.addCurve(to: pt(cx - r, bottom - ry), control1: pt(cx - r * 0.55, bottom), control2: pt(cx - r, bottom - ry * 0.45))
        path.addQuadCurve(to: pt(cx, top), control: pt(cx - r * 0.9, top + height * 0.45))
        path.closeSubpath()
        return path
    }
}

extension GraphicsContext {
    func paint(_ path: Path, _ color: Color) { fill(path, with: .color(color)) }
    func line(_ path: Path, _ color: Color, _ width: CGFloat) {
        stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    /// A soft drop shadow under a shape.
    func shadow(_ path: Path, _ p: Pen, opacity: Double = 0.25) {
        paint(path.offsetBy(dx: 0, dy: p.u(0.04)), .black.opacity(opacity))
    }
}

/// A repeatable pseudo-random number in 0..<1, for scattering stars, speckles, and petals.
func noise(_ i: Int, _ salt: Int = 0) -> Double {
    let x = sin(Double(i) * 12.9898 + Double(salt) * 78.233) * 43758.5453
    return x - x.rounded(.down)
}

// MARK: - Views

/// A fixed piece, single, or double in the current theme.
struct Piece: View {
    enum Kind: Equatable {
        case fixed, single, double(vertical: Bool)
    }

    @Environment(\.skin) private var skin
    let kind: Kind
    let width: CGFloat
    let height: CGFloat
    var look = Look()

    static func fixed(_ size: CGFloat) -> Piece { Piece(kind: .fixed, width: size, height: size) }
    static func single(_ size: CGFloat, variant: Int = 0, mistake: Bool = false) -> Piece {
        Piece(kind: .single, width: size, height: size, look: Look(variant: variant, mistake: mistake))
    }
    static func double(length: CGFloat, thickness: CGFloat, vertical: Bool = false,
                       variant: Int = 0, mistake: Bool = false) -> Piece {
        Piece(kind: .double(vertical: vertical), width: vertical ? thickness : length,
              height: vertical ? length : thickness, look: Look(variant: variant, mistake: mistake))
    }

    var body: some View {
        Group {
            if look.mistake && skin.art.mistakesMove {
                TimelineView(.animation(minimumInterval: 1 / 12)) { context in
                    canvas(time: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                canvas(time: 0)
            }
        }
        .frame(width: width, height: height)
    }

    private func canvas(time: Double) -> some View {
        let art = skin.art, kind = kind
        var look = look
        look.time = time
        return Canvas { gc, size in
            switch kind {
            case .fixed: art.drawFixed(&gc, Pen(size))
            case .single: art.drawSingle(&gc, Pen(size), look)
            case .double(let vertical):
                var upright = size
                if !vertical {
                    // Draw upright, then turn so the front points right.
                    gc.translateBy(x: size.width, y: 0)
                    gc.rotate(by: .degrees(90))
                    upright = CGSize(width: size.height, height: size.width)
                }
                art.drawDouble(&gc, Pen(upright), look)
            }
        }
    }
}

/// The current theme's full-screen backdrop.
struct ThemeBackground: View {
    @Environment(\.skin) private var skin
    var fullScreen = true

    var body: some View {
        let art = skin.art
        ZStack {
            LinearGradient(colors: art.backgroundColors, startPoint: .top, endPoint: .bottom)
            if art.backgroundMoves {
                TimelineView(.animation(minimumInterval: 1 / 20)) { context in
                    Canvas { gc, size in
                        art.drawBackground(&gc, size: size, time: context.date.timeIntervalSinceReferenceDate)
                    }
                }
            } else {
                Canvas { gc, size in art.drawBackground(&gc, size: size, time: 0) }
            }
        }
        .ignoresSafeArea(edges: fullScreen ? .all : [])
    }
}

struct PillButtonStyle: ButtonStyle {
    @Environment(\.skin) private var skin
    var color: Color?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(skin.palette.onButton)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background((color ?? skin.palette.button).opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.2)))
    }
}
