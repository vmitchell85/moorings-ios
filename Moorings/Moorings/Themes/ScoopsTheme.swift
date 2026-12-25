import SwiftUI

/// An ice cream parlor: umbrella carts, scoops, and banana splits on pastel waffle squares.
private enum Parlor {
    static let chocolate = Color(hex: 0x5A3A2E)
    static let strawberry = Color(hex: 0xF59AB0)
    static let mint = Color(hex: 0x8FDDBF)
    static let vanilla = Color(hex: 0xFFF1C9)
    static let cocoa = Color(hex: 0x8B5A43)
    static let pink = Color(hex: 0xEC5F86)
    static let cherry = Color(hex: 0xD62246)
    static let flavors = [strawberry, mint, cocoa]
    static let sprinkles = [Color(hex: 0xFF5C8A), Color(hex: 0x4FC3F7), Color(hex: 0xFFD54F),
                            Color(hex: 0x81C784), Color(hex: 0xBA68C8)]
    static let squares = [Color(hex: 0xD3F2E4), Color(hex: 0xFFDCE4), Color(hex: 0xFFF3D6)]
}

extension Palette {
    static let scoops = Palette(
        scheme: .light, text: Parlor.chocolate, mutedText: Color(hex: 0x7A5B4E), card: Color(hex: 0xFFF8EF),
        board: Color(hex: 0xE2B07A), frame: Color(hex: 0xB9814E), cell: Parlor.squares[2],
        fixedCell: Color(hex: 0xF4DDBF), mistakeCell: Color(hex: 0xFFC1C1), mark: Parlor.chocolate.opacity(0.45),
        accent: Parlor.pink, onAccent: .white, button: Color(hex: 0x3FAE93), onButton: .white, alert: Parlor.cherry,
        accentText: Color(hex: 0xC2365F))
}

struct ScoopsArt: ThemeArt {
    var backgroundColors: [Color] { [Color(hex: 0xFFE3EA), Color(hex: 0xFFF6E3), Color(hex: 0xDDF5EA)] }
    var backgroundMoves: Bool { true }

    /// Sprinkles drifting slowly down.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for i in 0..<70 {
            let x = noise(i, 1) * size.width
            let y = (noise(i, 2) * (size.height + 40) + t * (6 + noise(i, 3) * 6))
                .truncatingRemainder(dividingBy: size.height + 40) - 20
            var sprinkle = gc
            sprinkle.translateBy(x: x, y: y)
            sprinkle.rotate(by: .degrees(noise(i, 4) * 180 + t * 10))
            sprinkle.paint(Path(roundedRect: CGRect(x: -5, y: -1.6, width: 10, height: 3.2), cornerRadius: 1.6),
                           Parlor.sprinkles[i % 5].opacity(0.5))
        }
    }

    func cellColor(row: Int, col: Int, palette: Palette) -> Color { Parlor.squares[(row + col) % 3] }

    /// A faint waffle grid on every square.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {
        for i in 1..<4 {
            let f = CGFloat(i) / 4
            gc.stroke(p.poly([(f, 0), (0, f)], closed: false), with: .color(Parlor.cocoa.opacity(0.1)), lineWidth: 1)
            gc.stroke(p.poly([(1 - f, 0), (1, f)], closed: false), with: .color(Parlor.cocoa.opacity(0.1)), lineWidth: 1)
            gc.stroke(p.poly([(f, 1), (0, 1 - f)], closed: false), with: .color(Parlor.cocoa.opacity(0.1)), lineWidth: 1)
            gc.stroke(p.poly([(1 - f, 1), (1, 1 - f)], closed: false), with: .color(Parlor.cocoa.opacity(0.1)), lineWidth: 1)
        }
        gc.stroke(p.poly([(0, 0), (1, 1)], closed: false), with: .color(Parlor.cocoa.opacity(0.1)), lineWidth: 1)
        gc.stroke(p.poly([(1, 0), (0, 1)], closed: false), with: .color(Parlor.cocoa.opacity(0.1)), lineWidth: 1)
    }

    /// An ice cream cart under a striped umbrella.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.line(p.poly([(0.5, 0.36), (0.5, 0.58)], closed: false), Color(hex: 0x9E9E9E), p.u(0.035))
        var dome = Path()
        dome.move(to: p.pt(0.14, 0.4))
        dome.addQuadCurve(to: p.pt(0.86, 0.4), control: p.pt(0.5, -0.02))
        dome.closeSubpath()
        gc.paint(dome, Parlor.pink)
        gc.drawLayer { layer in
            layer.clip(to: dome)
            for x in [0.3, 0.58] as [CGFloat] { layer.paint(p.box(x, 0, 0.12, 0.42), .white) }
        }
        for i in 0..<4 {
            gc.paint(p.circle(0.23 + CGFloat(i) * 0.18, 0.41, 0.06), i.isMultiple(of: 2) ? Parlor.pink : .white)
        }
        gc.paint(p.oval(0.2, 0.84, 0.6, 0.08), .black.opacity(0.15))
        let cart = p.box(0.22, 0.54, 0.56, 0.28, r: 0.06)
        gc.paint(cart, Color(hex: 0x6CCFB0))
        gc.paint(p.box(0.22, 0.62, 0.56, 0.07), .white.opacity(0.85))
        gc.paint(p.circle(0.5, 0.655, 0.05), Parlor.strawberry)
        for x in [0.32, 0.68] as [CGFloat] {
            gc.paint(p.circle(x, 0.85, 0.065), Parlor.chocolate)
            gc.paint(p.circle(x, 0.85, 0.025), Color(hex: 0xBDBDBD))
        }
    }

    /// One scoop in a striped paper cup.
    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let flavor = Parlor.flavors[look.variant % 3]
        let cup = p.poly([(0.29, 0.6), (0.71, 0.6), (0.64, 0.9), (0.36, 0.9)])
        gc.shadow(cup, p, opacity: 0.12)
        gc.paint(cup, .white)
        gc.drawLayer { layer in
            layer.clip(to: cup)
            for x in [0.36, 0.5, 0.64] as [CGFloat] { layer.paint(p.box(x - 0.03, 0.6, 0.06, 0.3), Parlor.pink.opacity(0.7)) }
        }
        let ball = p.circle(0.5, 0.42, 0.25)
        gc.paint(ball, flavor)
        for i in 0..<5 { gc.paint(p.circle(0.28 + CGFloat(i) * 0.11, 0.6, 0.065), flavor) }
        gc.paint(p.oval(0.35, 0.24, 0.12, 0.09), .white.opacity(0.45))
        sprinkles(&gc, p, center: (0.5, 0.42), spread: 0.15, salt: look.variant)
        if look.mistake {
            drips(&gc, p, flavor: flavor, xs: [0.33, 0.52, 0.66], from: 0.6, lengths: [0.22, 0.3, 0.16])
            gc.paint(p.oval(0.24, 0.86, 0.52, 0.11), flavor.opacity(0.9))
        }
    }

    /// A banana split: two banana halves and three scoops in a glass boat dish.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let ry = 0.05 * p.w / p.h
        let dish = p.box(0.1, ry, 0.8, 1 - 2 * ry, r: 0.38)
        gc.shadow(dish, p, opacity: 0.15)
        gc.paint(dish, Color(hex: 0xCFEAF7))
        gc.stroke(dish, with: .color(.white), lineWidth: p.u(0.035))
        for x in [0.14, 0.7] as [CGFloat] {
            let banana = p.box(x, 0.1, 0.16, 0.8, r: 0.08)
            gc.paint(banana, Color(hex: 0xFFE08A))
            gc.stroke(banana, with: .color(Color(hex: 0xD9A93F)), lineWidth: p.u(0.02))
        }
        let order = [Parlor.strawberry, Parlor.vanilla, Parlor.cocoa]
        for (i, y) in ([0.25, 0.5, 0.75] as [CGFloat]).enumerated() {
            let flavor = order[(i + look.variant) % 3]
            gc.paint(p.circle(0.5, y + 0.02 * p.w / p.h, 0.27), .black.opacity(0.1))
            gc.paint(p.circle(0.5, y, 0.27), flavor)
            gc.paint(p.oval(0.36, y - 0.14 * p.w / p.h, 0.12, 0.09 * p.w / p.h), .white.opacity(0.45))
            sprinkles(&gc, p, center: (0.5, y), spread: 0.16, salt: i + look.variant * 3)
        }
        gc.line(p.poly([(0.5, 0.42), (0.6, 0.36)], closed: false), Color(hex: 0x5D8A3A), p.u(0.03))
        gc.paint(p.circle(0.5, 0.45, 0.1), Parlor.cherry)
        gc.paint(p.circle(0.47, 0.44, 0.03), .white.opacity(0.6))
        if look.mistake {
            drips(&gc, p, flavor: Parlor.strawberry, xs: [0.3, 0.5, 0.7], from: 0.78, lengths: [0.12, 0.18, 0.1])
            gc.paint(p.oval(0.08, 0.9, 0.84, 0.08), Parlor.cocoa.opacity(0.8))
        }
    }

    private func sprinkles(_ gc: inout GraphicsContext, _ p: Pen, center: (CGFloat, CGFloat), spread: CGFloat, salt: Int) {
        for i in 0..<5 {
            var s = gc
            s.translateBy(x: (center.0 + (noise(i, salt + 10) - 0.5) * 2 * spread) * p.w,
                          y: center.1 * p.h + (noise(i, salt + 20) - 0.5) * 2 * spread * p.w)
            s.rotate(by: .degrees(noise(i, salt + 30) * 180))
            let len = p.u(0.09)
            s.paint(Path(roundedRect: CGRect(x: -len / 2, y: -len * 0.18, width: len, height: len * 0.36),
                         cornerRadius: len * 0.18), Parlor.sprinkles[(i + salt) % 5])
        }
    }

    /// Melted drips running down from `from`.
    private func drips(_ gc: inout GraphicsContext, _ p: Pen, flavor: Color, xs: [CGFloat], from: CGFloat, lengths: [CGFloat]) {
        for (x, length) in zip(xs, lengths) {
            let l = length * p.w / p.h
            gc.paint(p.box(x - 0.04, from - 0.02, 0.08, l, r: 0.04), flavor)
            gc.paint(p.circle(x, from - 0.02 + l, 0.055), flavor)
        }
    }
}
