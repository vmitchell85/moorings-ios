import SwiftUI

/// A parking lot: EV chargers, compact cars, and box trucks on painted asphalt.
private enum Lot {
    static let asphalt = Color(hex: 0x2B2D31)
    static let space = Color(hex: 0x4A4D53)
    static let paint = Color(hex: 0xF4F1E6)
    static let mustard = Color(hex: 0xF2BA2C)
    static let cherry = Color(hex: 0xD7263D)
    static let teal = Color(hex: 0x14A3A8)
    static let glass = Color(hex: 0x1C2833)
    static let charger = Color(hex: 0x2FBF71)
    static let carColors = [cherry, teal, mustard]
}

extension Palette {
    static let parked = Palette(
        scheme: .dark, text: Color(hex: 0xF5F5F2), mutedText: Color(hex: 0xC9CDD3), card: Color(hex: 0x1D1F23),
        board: Color(hex: 0x24262A), frame: Lot.mustard, cell: Lot.space, fixedCell: Color(hex: 0x3D5A4B),
        mistakeCell: Color(hex: 0x6E5B22), mark: Lot.paint.opacity(0.6),
        accent: Lot.mustard, onAccent: Color(hex: 0x1D1F23), button: Lot.teal, onButton: .white, alert: Lot.cherry)
}

struct ParkedArt: ThemeArt {
    var backgroundColors: [Color] { [Color(hex: 0x1F2124), Lot.asphalt, Color(hex: 0x34373C)] }
    var mistakesMove: Bool { true }

    /// Speckled asphalt with faint dashed lane lines.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time: Double) {
        for i in 0..<260 {
            let x = noise(i, 1) * size.width, y = noise(i, 2) * size.height, r = 0.8 + noise(i, 3) * 1.4
            gc.paint(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), .white.opacity(0.05 + noise(i, 4) * 0.05))
        }
        var y: CGFloat = 70
        while y < size.height {
            for x in stride(from: CGFloat(-20), to: size.width, by: 60) {
                gc.paint(Path(roundedRect: CGRect(x: x, y: y, width: 30, height: 4), cornerRadius: 2),
                         Lot.mustard.opacity(0.08))
            }
            y += 190
        }
    }

    /// White stall lines down both sides of every space.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {
        for x in [0.07, 0.93] as [CGFloat] {
            gc.line(p.poly([(x, 0.1), (x, 0.9)], closed: false), Lot.paint.opacity(0.55), p.u(0.035))
        }
    }

    /// An EV charger: a white pedestal with a green bolt and a coiled cable.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.paint(p.oval(0.22, 0.78, 0.56, 0.12), .black.opacity(0.3))
        let body = p.box(0.3, 0.14, 0.36, 0.7, r: 0.08)
        gc.paint(body, Color(hex: 0xF2F4F5))
        gc.stroke(body, with: .color(Color(hex: 0x9AA3AB)), lineWidth: p.u(0.02))
        gc.paint(p.box(0.35, 0.2, 0.26, 0.14, r: 0.03), Lot.glass)
        gc.paint(p.box(0.38, 0.24, 0.12, 0.05, r: 0.01), Lot.charger.opacity(0.9))
        gc.paint(p.poly([(0.51, 0.4), (0.4, 0.58), (0.48, 0.58), (0.44, 0.74), (0.57, 0.53), (0.49, 0.53), (0.54, 0.4)]),
                 Lot.charger)
        var cable = Path()
        cable.move(to: p.pt(0.66, 0.5))
        cable.addCurve(to: p.pt(0.8, 0.7), control1: p.pt(0.86, 0.48), control2: p.pt(0.9, 0.62))
        gc.line(cable, Color(hex: 0x1E1F22), p.u(0.045))
        gc.paint(p.box(0.74, 0.66, 0.1, 0.12, r: 0.03), Color(hex: 0x1E1F22))
    }

    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let color = Lot.carColors[look.variant % 3]
        let x: CGFloat = 0.22, y: CGFloat = 0.07, cw: CGFloat = 0.56, ch: CGFloat = 0.86
        func at(_ fx: CGFloat, _ fy: CGFloat) -> (CGFloat, CGFloat) { (x + fx * cw, y + fy * ch) }
        // Mirrors, then the body.
        gc.paint(p.oval(x - 0.07, y + 0.27 * ch, 0.1, 0.06), color)
        gc.paint(p.oval(x + cw - 0.03, y + 0.27 * ch, 0.1, 0.06), color)
        let body = p.box(x, y, cw, ch, r: 0.17)
        gc.shadow(body, p)
        gc.fill(body, with: .linearGradient(Gradient(colors: [color, color.opacity(0.82)]),
                                            startPoint: p.pt(0.3, 0), endPoint: p.pt(0.7, 1)))
        gc.paint(p.box(x + 0.07, y + 0.22 * ch, cw - 0.14, 0.16 * ch, r: 0.06), Lot.glass)
        gc.paint(p.box(x + 0.08, y + 0.4 * ch, cw - 0.16, 0.28 * ch, r: 0.05), .white.opacity(0.18))
        gc.paint(p.box(x + 0.09, y + 0.7 * ch, cw - 0.18, 0.11 * ch, r: 0.04), Lot.glass)
        for fx in [0.12, 0.7] as [CGFloat] {
            let (hx, hy) = at(fx, 0.015)
            gc.paint(p.oval(hx, hy, 0.1, 0.04), Color(hex: 0xFFF6C2))
            let (tx, ty) = at(fx, 0.955)
            gc.paint(p.box(tx, ty, 0.1, 0.03, r: 0.01), Color(hex: 0xFF3B3B))
        }
        if look.mistake { mistake(&gc, p, look, body: p.rect(x, y, cw, ch)) }
    }

    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let color = Lot.carColors[look.variant % 3]
        let bw: CGFloat = 0.64, x = (1 - bw) / 2
        let top = 0.05 * p.w / p.h, bottom = 1 - top
        let length = bottom - top
        // Cab at the front.
        let cab = p.box(x, top, bw, length * 0.26, r: 0.16)
        gc.shadow(cab, p)
        gc.paint(cab, color)
        gc.paint(p.box(x + 0.08, top + length * 0.04, bw - 0.16, length * 0.08, r: 0.05), Lot.glass)
        gc.paint(p.box(x + 0.09, top + length * 0.13, bw - 0.18, length * 0.1, r: 0.04), .white.opacity(0.2))
        for fx in [x + 0.06, x + bw - 0.16] {
            gc.paint(p.oval(fx, top + 0.004, 0.1, 0.02), Color(hex: 0xFFF6C2))
        }
        // Cargo box with roof ribs and a stripe in the cab color.
        let box = p.box(x - 0.02, top + length * 0.28, bw + 0.04, length * 0.72, r: 0.06)
        gc.shadow(box, p)
        gc.paint(box, Color(hex: 0xEEF0F2))
        gc.paint(p.box(x + bw / 2 - 0.08, top + length * 0.3, 0.16, length * 0.68, r: 0.02), color.opacity(0.85))
        for i in 1..<8 {
            let ry = top + length * (0.28 + 0.72 * CGFloat(i) / 8)
            gc.line(p.poly([(x + 0.02, ry), (x + bw - 0.02, ry)], closed: false), .black.opacity(0.1), p.u(0.02))
        }
        if look.mistake { mistake(&gc, p, look, body: p.rect(x, top, bw, length)) }
    }

    /// A yellow ticket on the windshield and flashing hazard lights at the corners.
    private func mistake(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look, body: CGRect) {
        if Int(look.time * 3).isMultiple(of: 2) {
            for corner in [CGPoint(x: body.minX, y: body.minY), CGPoint(x: body.maxX, y: body.minY),
                           CGPoint(x: body.minX, y: body.maxY), CGPoint(x: body.maxX, y: body.maxY)] {
                let r = p.u(0.09)
                gc.paint(Path(ellipseIn: CGRect(x: corner.x - r, y: corner.y - r, width: 2 * r, height: 2 * r)),
                         Color(hex: 0xFF9F1C).opacity(0.85))
            }
        }
        var ticket = gc
        ticket.translateBy(x: body.midX, y: body.minY + min(body.height * 0.3, p.u(0.36)))
        ticket.rotate(by: .degrees(-12))
        let tw = p.u(0.32), th = p.u(0.22)
        let paper = Path(roundedRect: CGRect(x: -tw / 2, y: -th / 2, width: tw, height: th), cornerRadius: p.u(0.02))
        ticket.paint(paper.offsetBy(dx: 0, dy: p.u(0.02)), .black.opacity(0.3))
        ticket.paint(paper, Color(hex: 0xFFE14D))
        for i in 0..<3 {
            let ly = -th / 2 + th * (0.3 + 0.22 * CGFloat(i))
            ticket.line(Path { $0.move(to: CGPoint(x: -tw * 0.32, y: ly)); $0.addLine(to: CGPoint(x: tw * (i == 0 ? 0.32 : 0.15), y: ly)) },
                        .black.opacity(0.55), p.u(0.02))
        }
    }
}
