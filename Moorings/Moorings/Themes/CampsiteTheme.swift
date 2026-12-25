import SwiftUI

/// A forest campsite at dusk: tents, campfires, and canoes, with fireflies over the pines.
private enum Camp {
    static let forest = Color(hex: 0x0E2419)
    static let pine = Color(hex: 0x1C3F2A)
    static let meadow = Color(hex: 0xB7D39A)
    static let ember = Color(hex: 0xF08A24)
    static let flame = Color(hex: 0xFFC93C)
    static let log = Color(hex: 0x7A4A2A)
    static let canvas = [Color(hex: 0xE76F3C), Color(hex: 0x3F88C5), Color(hex: 0xE9C46A)]
    static let canoe = Color(hex: 0xB5532E)
    static let smoke = Color(hex: 0x8C8C8C)
}

extension Palette {
    static let campsite = Palette(
        scheme: .dark, text: Color(hex: 0xFFF3DE), mutedText: Color(hex: 0xD8CBB0), card: Color(hex: 0x132A1D),
        board: Color(hex: 0x3B2A1A), frame: Camp.ember, cell: Camp.meadow, fixedCell: Color(hex: 0x9CBE7E),
        mistakeCell: Color(hex: 0xD9C2B0), mark: Color(hex: 0x3E5A2C, opacity: 0.6),
        accent: Color(hex: 0xF6A833), onAccent: Color(hex: 0x24160A), button: Color(hex: 0x3F7A4A),
        onButton: .white, alert: Color(hex: 0xD9482B))
}

struct CampsiteArt: ThemeArt {
    var backgroundColors: [Color] { [Color(hex: 0x0A1A12), Camp.forest, Color(hex: 0x24402B)] }
    var backgroundMoves: Bool { true }
    var mistakesMove: Bool { true }

    /// Pine silhouettes along the bottom and fireflies blinking above them.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for i in 0..<16 {
            let x = CGFloat(i) / 15 * size.width + (noise(i, 1) - 0.5) * 30
            let h = 90 + noise(i, 2) * 90, base = size.height + 10, half = h * 0.28
            var tree = Path()
            tree.move(to: CGPoint(x: x, y: base - h))
            tree.addLine(to: CGPoint(x: x + half, y: base))
            tree.addLine(to: CGPoint(x: x - half, y: base))
            tree.closeSubpath()
            gc.paint(tree, Color(hex: 0x081510).opacity(0.85))
        }
        for i in 0..<40 {
            let glow = max(0, sin(t * (0.8 + noise(i, 3)) + noise(i, 4) * 6))
            guard glow > 0.2 else { continue }
            let x = noise(i, 5) * size.width + sin(t * 0.3 + Double(i)) * 12
            let y = noise(i, 6) * size.height * 0.85 + cos(t * 0.25 + Double(i)) * 10
            gc.paint(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)), Camp.flame.opacity(0.12 * glow))
            gc.paint(Path(ellipseIn: CGRect(x: x - 1.6, y: y - 1.6, width: 3.2, height: 3.2)), Camp.flame.opacity(0.8 * glow))
        }
    }

    /// A few grass tufts on each square.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {
        for i in 0..<3 {
            let seed = row * 6 + col + i * 37
            let x = 0.15 + noise(seed, 7) * 0.7, y = 0.2 + noise(seed, 8) * 0.65
            let tuft = p.poly([(x - 0.05, y), (x - 0.03, y - 0.07), (x, y), (x + 0.02, y - 0.08), (x + 0.05, y)], closed: false)
            gc.line(tuft, Color(hex: 0x6E9A52).opacity(0.5), p.u(0.02))
        }
    }

    /// A dome tent with an open door flap.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.paint(p.oval(0.1, 0.78, 0.8, 0.12), .black.opacity(0.2))
        let tent = p.poly([(0.5, 0.14), (0.88, 0.84), (0.12, 0.84)])
        gc.paint(tent, Color(hex: 0x2E8B57))
        gc.paint(p.poly([(0.5, 0.14), (0.88, 0.84), (0.62, 0.84)]), Color(hex: 0x24704A))
        gc.paint(p.poly([(0.5, 0.36), (0.62, 0.84), (0.38, 0.84)]), Color(hex: 0x163A28))
        gc.paint(p.poly([(0.5, 0.36), (0.38, 0.84), (0.3, 0.84)]), Color(hex: 0x3FA66E))
        gc.line(p.poly([(0.5, 0.06), (0.5, 0.16)], closed: false), Camp.log, p.u(0.03))
        for (x, dx) in [(0.12, -0.06), (0.88, 0.06)] as [(CGFloat, CGFloat)] {
            gc.line(p.poly([(x, 0.84), (x + dx, 0.9)], closed: false), Color(hex: 0xBDBDBD), p.u(0.025))
        }
    }

    /// Crossed logs ringed with stones, and a flame; a mistake smothers it in smoke.
    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        for i in 0..<8 {
            let a = Double(i) / 8 * 2 * .pi
            gc.paint(p.circle(0.5 + 0.3 * cos(a), 0.66 + 0.13 * sin(a), 0.065), Color(hex: 0x9E9A94))
        }
        for (from, to) in [((0.28, 0.78), (0.72, 0.6)), ((0.28, 0.6), (0.72, 0.78))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] {
            gc.line(p.poly([from, to], closed: false), Camp.log, p.u(0.1))
        }
        if look.mistake {
            for i in 0..<3 {
                let rise = (look.time * 0.4 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                gc.paint(p.circle(0.5 + sin(rise * 6) * 0.08, 0.6 - rise * 0.45, 0.1 + rise * 0.08),
                         Camp.smoke.opacity(0.8 * (1 - rise)))
            }
            gc.paint(p.drop(0.5, 0.66, width: 0.16, height: 0.16), Color(hex: 0xB0412A))
        } else {
            gc.paint(p.drop(0.5, 0.7, width: 0.4, height: 0.56), Camp.ember)
            gc.paint(p.drop(0.5, 0.7, width: 0.24, height: 0.36), Camp.flame)
            gc.paint(p.drop(0.5, 0.7, width: 0.1, height: 0.16), Color(hex: 0xFFF5CC))
        }
    }

    /// A canoe seen from above with two seats and a paddle.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let color = look.mistake ? Color(hex: 0x8C8C8C) : Camp.canvas[look.variant % 3]
        let ry = 0.04 * p.w / p.h
        var hull = Path()
        hull.move(to: p.pt(0.5, ry))
        hull.addCurve(to: p.pt(0.5, 1 - ry), control1: p.pt(0.95, 0.25), control2: p.pt(0.95, 0.75))
        hull.addCurve(to: p.pt(0.5, ry), control1: p.pt(0.05, 0.75), control2: p.pt(0.05, 0.25))
        gc.shadow(hull, p)
        gc.paint(hull, color)
        var inner = Path()
        inner.move(to: p.pt(0.5, ry + 0.06))
        inner.addCurve(to: p.pt(0.5, 1 - ry - 0.06), control1: p.pt(0.82, 0.28), control2: p.pt(0.82, 0.72))
        inner.addCurve(to: p.pt(0.5, ry + 0.06), control1: p.pt(0.18, 0.72), control2: p.pt(0.18, 0.28))
        gc.paint(inner, Color(hex: 0xE9B77A))
        for y in [0.32, 0.68] as [CGFloat] {
            gc.paint(p.box(0.26, y - 0.02, 0.48, 0.04, r: 0.02), Camp.log)
        }
        gc.line(p.poly([(0.36, 0.42), (0.64, 0.58)], closed: false), Color(hex: 0x5C3A1E), p.u(0.05))
        gc.paint(p.oval(0.6, 0.55, 0.12, 0.07), Color(hex: 0x5C3A1E))
        if look.mistake {
            let rise = (look.time * 0.4).truncatingRemainder(dividingBy: 1)
            gc.paint(p.circle(0.5, 0.5 - rise * 0.2, 0.2), Camp.smoke.opacity(0.6 * (1 - rise)))
        }
    }
}
