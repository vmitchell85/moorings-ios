import SwiftUI

/// A spring garden: beehives, flowers, and planter boxes, with petals drifting by.
private enum Bloom {
    static let leaf = Color(hex: 0x5E9E4F)
    static let soil = Color(hex: 0x6B4A33)
    static let honey = Color(hex: 0xE9B44C)
    static let petals = [Color(hex: 0xF48FB1), Color(hex: 0xB39DDB), Color(hex: 0xFFD54F)]
    static let wilted = Color(hex: 0xB49A7A)
    static let wood = Color(hex: 0xB07A4F)
}

extension Palette {
    static let garden = Palette(
        scheme: .light, text: Color(hex: 0x2F4A2B), mutedText: Color(hex: 0x5E7458), card: Color(hex: 0xF9FCF3),
        board: Color(hex: 0x8A6648), frame: Color(hex: 0x6E9A52), cell: Color(hex: 0xDDF0D0), fixedCell: Color(hex: 0xC9E4B4),
        mistakeCell: Color(hex: 0xF3D3C8), mark: Color(hex: 0x2F4A2B, opacity: 0.4),
        accent: Color(hex: 0xF27BA4), onAccent: .white, button: Color(hex: 0x5FA05A), onButton: .white,
        alert: Color(hex: 0xD9574F), accentText: Color(hex: 0xB83D68))
}

struct GardenArt: ThemeArt {
    var backgroundColors: [Color] { [Color(hex: 0xE6F3FF), Color(hex: 0xF4F9EA), Color(hex: 0xDDEFD0)] }
    var backgroundMoves: Bool { true }

    /// Petals drifting down on a breeze.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for i in 0..<34 {
            let fall = (noise(i, 1) + t * (0.012 + noise(i, 2) * 0.01)).truncatingRemainder(dividingBy: 1)
            let x = noise(i, 3) * size.width + sin(t * 0.5 + Double(i)) * 24
            let y = fall * (size.height + 40) - 20
            var petal = gc
            petal.translateBy(x: x, y: y)
            petal.rotate(by: .degrees(t * 20 + noise(i, 4) * 360))
            petal.paint(Path(ellipseIn: CGRect(x: -6, y: -3.5, width: 12, height: 7)), Bloom.petals[i % 3].opacity(0.45))
        }
    }

    /// A couple of clover leaves on each square.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {
        let seed = row * 6 + col
        let x = 0.2 + noise(seed, 5) * 0.6, y = 0.2 + noise(seed, 6) * 0.6
        for a in [0.0, 2.1, 4.2] {
            gc.paint(p.circle(x + 0.04 * cos(a), y + 0.04 * sin(a), 0.04), Bloom.leaf.opacity(0.2))
        }
    }

    /// A straw skep hive with a bee buzzing by.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.paint(p.oval(0.16, 0.82, 0.68, 0.1), .black.opacity(0.15))
        let bands: [(y: CGFloat, half: CGFloat)] = [(0.66, 0.34), (0.52, 0.31), (0.38, 0.26), (0.26, 0.18)]
        for band in bands {
            let shape = p.box(0.5 - band.half, band.y, band.half * 2, 0.18, r: 0.09)
            gc.paint(shape, Bloom.honey)
            gc.stroke(shape, with: .color(Color(hex: 0xB98222)), lineWidth: p.u(0.02))
        }
        gc.paint(p.circle(0.5, 0.24, 0.12), Bloom.honey)
        gc.paint(p.oval(0.42, 0.68, 0.16, 0.12), Color(hex: 0x3B2A1A))
        // The bee.
        gc.paint(p.oval(0.7, 0.12, 0.12, 0.12), .white.opacity(0.8))
        gc.paint(p.oval(0.64, 0.18, 0.18, 0.12), Color(hex: 0xFFD23F))
        gc.paint(p.box(0.7, 0.18, 0.03, 0.12), Color(hex: 0x2B2B2B))
        gc.paint(p.box(0.76, 0.18, 0.03, 0.12), Color(hex: 0x2B2B2B))
    }

    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        flower(&gc, p, cx: 0.5, cy: 0.38, r: 0.28, color: Bloom.petals[look.variant % 3], wilted: look.mistake, stem: 0.9)
    }

    /// A wooden planter box with three flowers.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let k = p.w / p.h
        let box = p.box(0.14, 0.05 * k, 0.72, 1 - 0.1 * k, r: 0.08)
        gc.shadow(box, p)
        gc.paint(box, Bloom.wood)
        for i in 1..<4 {
            let x = 0.14 + 0.72 * CGFloat(i) / 4
            gc.line(p.poly([(x, 0.05 * k + 0.01), (x, 1 - 0.05 * k - 0.01)], closed: false), .black.opacity(0.12), p.u(0.02))
        }
        gc.paint(p.box(0.22, 0.05 * k + 0.08 * k, 0.56, 1 - 0.26 * k, r: 0.05), Bloom.soil)
        for (i, y) in ([0.22, 0.5, 0.78] as [CGFloat]).enumerated() {
            flower(&gc, p, cx: 0.5, cy: y, r: 0.2, color: Bloom.petals[(i + look.variant) % 3], wilted: look.mistake, stem: nil)
        }
    }

    /// Five petals around a center; wilted petals droop and fade to brown.
    private func flower(_ gc: inout GraphicsContext, _ p: Pen, cx: CGFloat, cy: CGFloat, r: CGFloat,
                        color: Color, wilted: Bool, stem: CGFloat?) {
        let k = p.w / p.h
        if let stem {
            gc.line(p.poly([(cx, cy), (cx, stem)], closed: false), wilted ? Bloom.wilted : Bloom.leaf, p.u(0.05))
            gc.paint(p.oval(cx, cy + 0.22, 0.2, 0.1), wilted ? Bloom.wilted : Bloom.leaf)
            gc.paint(p.oval(cx - 0.2, cy + 0.3, 0.2, 0.1), wilted ? Bloom.wilted : Bloom.leaf)
        }
        let droop: CGFloat = wilted ? 0.08 : 0
        for i in 0..<5 {
            let a = Double(i) / 5 * 2 * .pi - .pi / 2
            let px = cx + r * 0.62 * cos(a), py = cy + (r * 0.62 * sin(a) + droop * (1 + sin(a))) * k
            gc.paint(p.circle(px, py, r * 0.5), wilted ? Bloom.wilted : color)
        }
        gc.paint(p.circle(cx, cy + droop * k, r * 0.38), wilted ? Color(hex: 0x8A6E4E) : Color(hex: 0xFFC93C))
        if !wilted { gc.paint(p.circle(cx - r * 0.12, cy - r * 0.12 * k, r * 0.12), .white.opacity(0.5)) }
    }
}
