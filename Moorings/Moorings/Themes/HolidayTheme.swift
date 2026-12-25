import SwiftUI

/// The original Tree Toppers look: Christmas trees, gold stars, and falling snow.
private enum Festive {
    static let night = Color(red: 0.04, green: 0.13, blue: 0.12)
    static let pine = Color(red: 0.07, green: 0.36, blue: 0.22)
    static let pineMid = Color(red: 0.11, green: 0.46, blue: 0.27)
    static let pineLight = Color(red: 0.16, green: 0.55, blue: 0.32)
    static let berry = Color(red: 0.78, green: 0.13, blue: 0.18)
    static let gold = Color(red: 1.0, green: 0.80, blue: 0.25)
    static let snow = Color(red: 0.96, green: 0.97, blue: 1.0)
    static let frost = Color(red: 0.86, green: 0.91, blue: 0.95)
    static let trunk = Color(red: 0.45, green: 0.27, blue: 0.13)
}

extension Palette {
    static let holiday = Palette(
        scheme: .dark, text: Festive.snow, mutedText: Festive.frost, card: Festive.night,
        board: Festive.berry.opacity(0.85), frame: Festive.gold, cell: Festive.frost,
        fixedCell: Color(red: 0.8, green: 0.9, blue: 0.84), mistakeCell: Color(red: 1, green: 0.8, blue: 0.8),
        mark: Festive.pine.opacity(0.6), accent: Festive.gold, onAccent: Festive.night, button: Festive.pineLight,
        onButton: .white, alert: Festive.berry)
}

struct HolidayArt: ThemeArt {
    var backgroundColors: [Color] { [Festive.night, Color(red: 0.05, green: 0.22, blue: 0.17)] }
    var backgroundMoves: Bool { true }

    /// Gently falling snow.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for i in 0..<70 {
            let speed = 0.02 + noise(i, 1) * 0.04, phase = noise(i, 2), flake = 1.5 + noise(i, 3) * 2.5
            let y = (phase + t * speed).truncatingRemainder(dividingBy: 1) * (size.height + 20) - 10
            let x = noise(i, 4) * size.width + sin(t * 0.6 + phase * 6) * (6 + noise(i, 5) * 14)
            gc.paint(Path(ellipseIn: CGRect(x: x, y: y, width: flake, height: flake)), .white.opacity(0.55))
        }
    }

    /// A Christmas tree: three stacked tiers on a trunk, with a few baubles.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.paint(p.box(0.44, 0.76, 0.12, 0.14), Festive.trunk)
        let tiers: [(top: CGFloat, bottom: CGFloat, half: CGFloat)] = [(0.08, 0.40, 0.22), (0.26, 0.60, 0.30), (0.44, 0.80, 0.38)]
        for (i, tier) in tiers.enumerated().reversed() {
            var path = Path()
            path.move(to: p.pt(0.5, tier.top))
            path.addLine(to: p.pt(0.5 + tier.half, tier.bottom))
            path.addQuadCurve(to: p.pt(0.5 - tier.half, tier.bottom), control: p.pt(0.5, tier.bottom + 0.05))
            path.closeSubpath()
            gc.paint(path, [Festive.pineLight, Festive.pineMid, Festive.pine][i])
        }
        for (x, y, color) in [(0.42, 0.36, Festive.berry), (0.6, 0.53, Festive.gold), (0.38, 0.7, Festive.gold),
                              (0.66, 0.74, Festive.berry)] as [(CGFloat, CGFloat, Color)] {
            gc.paint(p.circle(x, y, 0.035), color)
        }
    }

    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        star(&gc, p, cx: 0.5, cy: 0.52, r: 0.38, mistake: look.mistake)
    }

    /// Two stars on one gold tile covering both squares.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let k = p.w / p.h
        let tile = p.box(0.04, 0.04 * k, 0.92, 1 - 0.08 * k, r: 0.25)
        gc.paint(tile, (look.mistake ? Festive.berry : Festive.gold).opacity(0.18))
        gc.stroke(tile, with: .color(look.mistake ? Festive.berry : Festive.gold), lineWidth: p.u(0.03))
        star(&gc, p, cx: 0.5, cy: 0.27, r: 0.34, mistake: look.mistake)
        star(&gc, p, cx: 0.5, cy: 0.75, r: 0.34, mistake: look.mistake)
    }

    /// A glowing gold star with an orange edge; berry red when it is a mistake.
    private func star(_ gc: inout GraphicsContext, _ p: Pen, cx: CGFloat, cy: CGFloat, r: CGFloat, mistake: Bool) {
        let color = mistake ? Festive.berry : Festive.gold
        gc.paint(p.circle(cx, cy, r * 0.9), color.opacity(0.18))
        let shape = p.star(cx, cy, r, inner: 0.48)
        gc.paint(shape, color)
        gc.stroke(shape, with: .color(Color.orange.opacity(0.6)), style: StrokeStyle(lineWidth: p.u(0.025), lineJoin: .round))
        gc.paint(p.star(cx - r * 0.12, cy - r * 0.12 * p.w / p.h, r * 0.3, inner: 0.5), .white.opacity(0.35))
    }
}
