import SwiftUI

/// Deep space: ringed planets, small ships, and container freighters over a violet starfield.
private enum Space {
    static let void = Color(hex: 0x07061A)
    static let violet = Color(hex: 0x7C5CFF)
    static let cyan = Color(hex: 0x3DE0D0)
    static let hull = Color(hex: 0xDCE2F0)
    static let alert = Color(hex: 0xFF4F7A)
    static let engine = Color(hex: 0xFF9F43)
    static let trims = [cyan, Color(hex: 0xFF6FD8), Color(hex: 0xFFD23F)]
    static let planets: [(Color, Color)] = [(Color(hex: 0xF7A65A), Color(hex: 0xC4452B))]
}

extension Palette {
    static let spaceDock = Palette(
        scheme: .dark, text: Color(hex: 0xEEECFF), mutedText: Color(hex: 0xB9B4E8), card: Color(hex: 0x120F2E),
        board: Color(hex: 0x1A1642), frame: Space.violet, cell: Color(hex: 0x2A2560), fixedCell: Color(hex: 0x3B3080),
        mistakeCell: Color(hex: 0x5E1F45), mark: Color(hex: 0xB9B4E8, opacity: 0.55),
        accent: Space.cyan, onAccent: Space.void, button: Color(hex: 0x5B3FD9), onButton: .white, alert: Space.alert)
}

struct SpaceDockArt: ThemeArt {
    var backgroundColors: [Color] { [Space.void, Color(hex: 0x140F38), Color(hex: 0x24104A)] }
    var backgroundMoves: Bool { true }
    var mistakesMove: Bool { true }

    /// Nebula glow and twinkling stars.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for (cx, cy, r, color) in [(0.8, 0.2, 0.55, Color(hex: 0xB83DFF)), (0.15, 0.75, 0.5, Color(hex: 0x2F6BFF))]
            as [(CGFloat, CGFloat, CGFloat, Color)] {
            let center = CGPoint(x: cx * size.width, y: cy * size.height), radius = r * max(size.width, size.height)
            gc.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)),
                    with: .radialGradient(Gradient(colors: [color.opacity(0.22), .clear]), center: center,
                                          startRadius: 0, endRadius: radius))
        }
        for i in 0..<150 {
            let twinkle = 0.45 + 0.55 * abs(sin(t * (0.5 + noise(i, 1) * 1.5) + noise(i, 2) * 6))
            let r = 0.6 + noise(i, 3) * 1.6
            let x = noise(i, 4) * size.width, y = noise(i, 5) * size.height
            gc.paint(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), .white.opacity(0.75 * twinkle))
        }
    }

    /// A faint docking grid on every square.
    func drawCell(_ gc: inout GraphicsContext, _ p: Pen, row: Int, col: Int) {
        for f in [0.25, 0.75] as [CGFloat] {
            gc.paint(p.circle(f, f, 0.015), .white.opacity(0.18))
            gc.paint(p.circle(1 - f, f, 0.015), .white.opacity(0.18))
        }
    }

    /// A ringed planet.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        var ring = gc
        ring.translateBy(x: p.w / 2, y: p.h / 2)
        ring.rotate(by: .degrees(-18))
        let back = Path(ellipseIn: CGRect(x: -p.u(0.44), y: -p.u(0.12), width: p.u(0.88), height: p.u(0.24)))
        ring.stroke(back, with: .color(Color(hex: 0xF5D7A1).opacity(0.5)), lineWidth: p.u(0.05))
        let planet = p.circle(0.5, 0.5, 0.27)
        gc.fill(planet, with: .linearGradient(Gradient(colors: [Space.planets[0].0, Space.planets[0].1]),
                                              startPoint: p.pt(0.3, 0.25), endPoint: p.pt(0.7, 0.78)))
        gc.drawLayer { layer in
            layer.clip(to: planet)
            layer.paint(p.box(0.1, 0.42, 0.8, 0.05), .white.opacity(0.18))
            layer.paint(p.box(0.1, 0.56, 0.8, 0.04), .black.opacity(0.12))
        }
        gc.paint(p.circle(0.42, 0.4, 0.05), .white.opacity(0.25))
        // The front half of the ring passes over the planet.
        ring.drawLayer { front in
            front.clip(to: Path(CGRect(x: -p.w, y: 0, width: 2 * p.w, height: p.h)))
            front.stroke(back, with: .color(Color(hex: 0xF5D7A1)), lineWidth: p.u(0.05))
        }
    }

    /// A small starfighter pointing up.
    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let trim = Space.trims[look.variant % 3]
        if look.mistake { alert(&gc, p, look, CGRect(x: 0.12 * p.w, y: 0.1 * p.h, width: 0.76 * p.w, height: 0.8 * p.h)) }
        gc.paint(p.drop(0.5, 0.94, width: 0.14, height: 0.16), Space.engine.opacity(0.9))
        let wings = p.poly([(0.5, 0.36), (0.88, 0.74), (0.86, 0.82), (0.14, 0.82), (0.12, 0.74)])
        gc.shadow(wings, p)
        gc.paint(wings, trim)
        let body = p.box(0.39, 0.1, 0.22, 0.72, r: 0.11)
        gc.paint(body, Space.hull)
        gc.paint(p.oval(0.43, 0.22, 0.14, 0.2), Color(hex: 0x1B3A6B))
        gc.paint(p.oval(0.45, 0.24, 0.05, 0.08), .white.opacity(0.6))
        gc.paint(p.box(0.42, 0.78, 0.16, 0.06, r: 0.02), Color(hex: 0x6B7280))
    }

    /// A long freighter: bridge at the front, a stack of cargo pods, engines behind.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let k = p.w / p.h
        if look.mistake { alert(&gc, p, look, CGRect(x: 0.08 * p.w, y: 0.03 * p.h, width: 0.84 * p.w, height: 0.94 * p.h)) }
        for x in [0.36, 0.64] as [CGFloat] {
            gc.paint(p.drop(x, 1 - 0.01, width: 0.14, height: 0.12 * k), Space.engine.opacity(0.9))
        }
        let spine = p.box(0.44, 0.08 * k, 0.12, 1 - 0.2 * k)
        gc.paint(spine, Color(hex: 0x9AA3B5))
        let bridge = p.box(0.26, 0.05 * k, 0.48, 0.34 * k, r: 0.14)
        gc.shadow(bridge, p)
        gc.paint(bridge, Space.hull)
        gc.paint(p.box(0.34, 0.12 * k, 0.32, 0.1 * k, r: 0.04), Color(hex: 0x1B3A6B))
        let pods = 5, top = 0.44 * k, bottom = 1 - 0.18 * k, gap = 0.03 * k
        let podHeight = (bottom - top - gap * CGFloat(pods - 1)) / CGFloat(pods)
        for i in 0..<pods {
            let y = top + CGFloat(i) * (podHeight + gap)
            let color = Space.trims[(i + look.variant) % 3]
            gc.paint(p.box(0.2, y, 0.6, podHeight, r: 0.05), color)
            gc.paint(p.box(0.2, y, 0.6, podHeight * 0.3, r: 0.05), .white.opacity(0.25))
        }
        gc.paint(p.box(0.3, 1 - 0.16 * k, 0.4, 0.1 * k, r: 0.03), Color(hex: 0x6B7280))
    }

    /// A pulsing red shield around a ship in the wrong place.
    private func alert(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look, _ rect: CGRect) {
        let pulse = 0.5 + 0.5 * sin(look.time * 6)
        let shield = Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) / 2)
        gc.paint(shield, Space.alert.opacity(0.18 + 0.2 * pulse))
        gc.stroke(shield, with: .color(Space.alert.opacity(0.6 + 0.4 * pulse)), lineWidth: p.u(0.04))
    }
}
