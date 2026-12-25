import SwiftUI

/// A summer picnic: gingham blankets, wicker baskets, and long sub sandwiches on the grass.
private enum Lunch {
    static let ink = Color(hex: 0x3A2414)
    static let gingham = Color(hex: 0xD93A3A)
    static let wicker = Color(hex: 0xC98A4B)
    static let wickerDark = Color(hex: 0x8F5A2A)
    static let bread = Color(hex: 0xE3A857)
    static let lettuce = Color(hex: 0x6CC04A)
    static let tomato = Color(hex: 0xE5483B)
    static let cloths = [gingham, Color(hex: 0x2F80ED), Color(hex: 0xF2C94C)]
}

extension Palette {
    static let picnic = Palette(
        scheme: .light, text: Lunch.ink, mutedText: Color(hex: 0x5C4632), card: Color(hex: 0xFFF8EC),
        board: Color(hex: 0x8A5A35), frame: Lunch.gingham, cell: Color(hex: 0x9ED47F), fixedCell: Color(hex: 0x8CC86C),
        mistakeCell: Color(hex: 0xE8C9A0), mark: Lunch.ink.opacity(0.45),
        accent: Color(hex: 0xFFB300), onAccent: Lunch.ink, button: Color(hex: 0x2E7D32), onButton: .white,
        alert: Color(hex: 0xD84315), accentText: Color(hex: 0x946300))
}

struct PicnicArt: ThemeArt {
    var backgroundColors: [Color] { [Color(hex: 0x9FD8F7), Color(hex: 0xD8F0C8), Color(hex: 0x9ED47F)] }
    var backgroundMoves: Bool { true }

    /// Clouds drifting across the sky and daisies in the grass.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for i in 0..<5 {
            let speed = 6 + noise(i, 1) * 6
            let x = (noise(i, 2) * (size.width + 200) + t * speed).truncatingRemainder(dividingBy: size.width + 200) - 100
            let y = 40 + noise(i, 3) * size.height * 0.3
            for (dx, dy, r) in [(0.0, 0.0, 22.0), (24, -10, 26), (50, 0, 20), (26, 8, 20)] {
                gc.paint(Path(ellipseIn: CGRect(x: x + dx - r, y: y + dy - r, width: 2 * r, height: 2 * r)), .white.opacity(0.75))
            }
        }
        for i in 0..<40 {
            let x = noise(i, 4) * size.width, y = size.height * (0.55 + noise(i, 5) * 0.45)
            for a in stride(from: 0.0, to: 2 * .pi, by: .pi / 3) {
                gc.paint(Path(ellipseIn: CGRect(x: x + 4 * cos(a) - 2.5, y: y + 4 * sin(a) - 2.5, width: 5, height: 5)),
                         .white.opacity(0.7))
            }
            gc.paint(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)), Color(hex: 0xFFC93C))
        }
    }

    /// Mown stripes across the grass.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {
        if (row + col).isMultiple(of: 2) { gc.paint(p.box(0, 0, 1, 1), .white.opacity(0.1)) }
    }

    /// A red gingham blanket, laid a little crooked, with fringe.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        var cloth = gc
        cloth.translateBy(x: p.w / 2, y: p.h / 2)
        cloth.rotate(by: .degrees(-8))
        let s = p.u(0.7)
        let square = Path(CGRect(x: -s / 2, y: -s / 2, width: s, height: s))
        cloth.paint(square.offsetBy(dx: 0, dy: p.u(0.03)), .black.opacity(0.2))
        cloth.paint(square, .white)
        cloth.drawLayer { layer in
            layer.clip(to: square)
            let stripes = 5
            for i in 0..<stripes where i.isMultiple(of: 2) {
                let o = -s / 2 + s * CGFloat(i) / CGFloat(stripes)
                layer.paint(Path(CGRect(x: o, y: -s / 2, width: s / CGFloat(stripes), height: s)), Lunch.gingham.opacity(0.55))
                layer.paint(Path(CGRect(x: -s / 2, y: o, width: s, height: s / CGFloat(stripes))), Lunch.gingham.opacity(0.55))
            }
        }
        for i in 0..<7 {
            let x = -s / 2 + s * (CGFloat(i) + 0.5) / 7
            for y in [-s / 2, s / 2] {
                cloth.line(Path { $0.move(to: CGPoint(x: x, y: y)); $0.addLine(to: CGPoint(x: x, y: y + (y < 0 ? -1 : 1) * p.u(0.05))) },
                           Lunch.gingham, p.u(0.025))
            }
        }
    }

    /// A wicker basket with a handle and a cloth peeking out.
    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        var handle = Path()
        handle.move(to: p.pt(0.27, 0.44))
        handle.addCurve(to: p.pt(0.73, 0.44), control1: p.pt(0.27, 0.08), control2: p.pt(0.73, 0.08))
        gc.line(handle, Lunch.wickerDark, p.u(0.06))
        let basket = p.poly([(0.16, 0.42), (0.84, 0.42), (0.74, 0.86), (0.26, 0.86)])
        gc.shadow(basket, p, opacity: 0.2)
        gc.paint(basket, Lunch.wicker)
        gc.drawLayer { layer in
            layer.clip(to: basket)
            for y in stride(from: 0.5, to: 0.9, by: 0.1) as StrideTo<CGFloat> {
                layer.line(p.poly([(0.1, y), (0.9, y)], closed: false), Lunch.wickerDark.opacity(0.6), p.u(0.02))
            }
            for x in stride(from: 0.24, to: 0.84, by: 0.1) as StrideTo<CGFloat> {
                layer.line(p.poly([(x, 0.42), (x + 0.02, 0.9)], closed: false), Lunch.wickerDark.opacity(0.35), p.u(0.02))
            }
        }
        let cloth = Lunch.cloths[look.variant % 3]
        gc.paint(p.poly([(0.2, 0.42), (0.34, 0.3), (0.5, 0.4), (0.64, 0.28), (0.8, 0.42)]), cloth)
        gc.paint(p.box(0.14, 0.39, 0.72, 0.07, r: 0.03), Lunch.wickerDark)
        if look.mistake { ants(&gc, p, look) }
    }

    /// A long sub: lettuce frill, a seeded roll, and a toothpick with an olive at each end.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let k = p.w / p.h
        let frill = p.box(0.14, 0.08 * k, 0.72, 1 - 0.16 * k, r: 0.3)
        gc.shadow(frill, p, opacity: 0.2)
        gc.paint(frill, Lunch.lettuce)
        for i in 0..<9 {
            let y = 0.12 * k + (1 - 0.24 * k) * CGFloat(i) / 8
            gc.paint(p.circle(0.16, y, 0.06), Lunch.lettuce)
            gc.paint(p.circle(0.84, y, 0.06), Lunch.lettuce)
        }
        for y in [0.3, 0.55, 0.78] as [CGFloat] { gc.paint(p.oval(0.72, y, 0.16, 0.07), Lunch.tomato) }
        let roll = p.box(0.22, 0.1 * k, 0.56, 1 - 0.2 * k, r: 0.28)
        gc.fill(roll, with: .linearGradient(Gradient(colors: [Color(hex: 0xF2C27A), Lunch.bread]),
                                            startPoint: p.pt(0.25, 0), endPoint: p.pt(0.8, 0)))
        gc.stroke(roll, with: .color(Color(hex: 0xB9772F)), lineWidth: p.u(0.025))
        for i in 0..<14 {
            let x = 0.32 + noise(i, look.variant + 3) * 0.36, y = 0.18 * k + noise(i, look.variant + 7) * (1 - 0.36 * k)
            gc.paint(p.oval(x, y, 0.04, 0.025 * k * 2), Color(hex: 0xFFF3D6))
        }
        for y in [0.24, 0.76] as [CGFloat] {
            gc.line(p.poly([(0.5, y - 0.06), (0.5, y + 0.03)], closed: false), Color(hex: 0xE6D2A8), p.u(0.025))
            gc.paint(p.circle(0.5, y - 0.07, 0.065), Color(hex: 0x4E6B2E))
            gc.paint(p.circle(0.5, y - 0.07, 0.025), Lunch.tomato)
        }
        if look.mistake { ants(&gc, p, look) }
    }

    /// A trail of ants on food in the wrong place.
    private func ants(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        for i in 0..<4 {
            let x = 0.24 + CGFloat(i) * 0.16, y = 0.3 + CGFloat(i % 2) * 0.4
            var ant = gc
            ant.translateBy(x: x * p.w, y: y * p.h)
            ant.rotate(by: .degrees(Double(i) * 40 - 30))
            let s = p.u(0.035)
            for dx in [-1.6, 0, 1.6] as [CGFloat] {
                ant.paint(Path(ellipseIn: CGRect(x: dx * s - s, y: -s * 0.8, width: 2 * s, height: 1.6 * s)), Lunch.ink)
            }
            for dx in [-0.8, 0.8] as [CGFloat] {
                ant.line(Path { $0.move(to: CGPoint(x: dx * s, y: -1.8 * s)); $0.addLine(to: CGPoint(x: dx * s, y: 1.8 * s)) },
                         Lunch.ink, s * 0.35)
            }
        }
    }
}
