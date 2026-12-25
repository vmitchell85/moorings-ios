import SwiftUI

/// Night harbor: buoys, dinghies, and longboats on slow swells. The default theme.
private enum Harbor {
    static let navy = Color(red: 0.04, green: 0.10, blue: 0.18)
    static let deep = Color(red: 0.06, green: 0.18, blue: 0.29)
    static let teal = Color(red: 0.12, green: 0.48, blue: 0.55)
    static let water = Color(red: 0.84, green: 0.93, blue: 0.94)
    static let shallows = Color(red: 0.72, green: 0.86, blue: 0.88)
    static let amber = Color(red: 0.95, green: 0.71, blue: 0.27)
    static let wood = Color(red: 0.80, green: 0.47, blue: 0.18)
    static let cream = Color(red: 1.0, green: 0.96, blue: 0.86)
    static let coral = Color(red: 0.91, green: 0.34, blue: 0.29)
    static let foam = Color(red: 0.96, green: 0.98, blue: 0.98)
}

extension Palette {
    static let moorings = Palette(
        scheme: .dark, text: Harbor.foam, mutedText: Harbor.water, card: Harbor.navy, board: Harbor.deep,
        frame: Harbor.teal, cell: Harbor.water, fixedCell: Harbor.shallows,
        mistakeCell: Color(red: 1, green: 0.85, blue: 0.82), mark: Harbor.teal.opacity(0.6),
        accent: Harbor.amber, onAccent: Harbor.navy, button: Harbor.teal, onButton: .white, alert: Harbor.coral)
}

struct MooringsArt: ThemeArt {
    var backgroundColors: [Color] { [Harbor.navy, Harbor.deep, Color(red: 0.05, green: 0.27, blue: 0.35)] }
    var backgroundMoves: Bool { true }

    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time t: Double) {
        for i in 0..<14 {
            let baseY = size.height * (CGFloat(i) + 0.5) / 14
            var path = Path()
            for x in stride(from: 0, through: size.width, by: 8) {
                let y = baseY + sin(x / 46 + t * 0.5 + Double(i) * 1.7) * 5
                x == 0 ? path.move(to: CGPoint(x: x, y: y)) : path.addLine(to: CGPoint(x: x, y: y))
            }
            gc.stroke(path, with: .color(.white.opacity(0.035 + 0.01 * Double(i % 3))), lineWidth: 1.5)
        }
    }

    /// A red-and-white mooring buoy with a ripple ring.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.stroke(p.circle(0.5, 0.5, 0.42), with: .color(Harbor.teal.opacity(0.35)), lineWidth: p.u(0.03))
        gc.stroke(p.circle(0.5, 0.5, 0.34), with: .color(Harbor.teal.opacity(0.55)), lineWidth: p.u(0.03))
        gc.paint(p.circle(0.5, 0.53, 0.25), .black.opacity(0.15))
        let ball = p.circle(0.5, 0.5, 0.24)
        gc.paint(ball, Harbor.coral)
        gc.drawLayer { layer in
            layer.clip(to: ball)
            layer.paint(p.box(0, 0.44, 1, 0.12), .white)
        }
        gc.paint(p.circle(0.41, 0.4, 0.06), .white.opacity(0.55))
    }

    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        hull(&gc, p.rect(0.22, 0.07, 0.56, 0.86), seats: 1, mistake: look.mistake)
    }

    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let beam = p.w * 0.62, length = p.h - p.w * 0.14
        hull(&gc, CGRect(x: (p.w - beam) / 2, y: (p.h - length) / 2, width: beam, height: length),
             seats: 3, mistake: look.mistake)
    }

    /// A wooden hull seen from above, bow at the top, with cross seats.
    private func hull(_ gc: inout GraphicsContext, _ rect: CGRect, seats: Int, mistake: Bool) {
        let color = mistake ? Harbor.coral : Harbor.amber
        let outer = HullShape().path(in: rect)
        gc.paint(outer.offsetBy(dx: 0, dy: rect.width * 0.06), .black.opacity(0.25))
        gc.fill(outer, with: .linearGradient(Gradient(colors: [color, Harbor.wood]),
                                             startPoint: rect.origin, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        let inset = rect.width * 0.16
        gc.paint(HullShape().path(in: rect.insetBy(dx: inset, dy: inset)), Harbor.cream)
        let seatWidth = rect.width * 0.62, seatHeight = rect.width * 0.12
        let usable = rect.height * 0.8
        for i in 0..<seats {
            let y = rect.minY + rect.height * 0.1 + usable * CGFloat(i + 1) / CGFloat(seats + 1)
            gc.paint(Path(roundedRect: CGRect(x: rect.midX - seatWidth / 2, y: y - seatHeight / 2,
                                              width: seatWidth, height: seatHeight), cornerRadius: seatHeight / 2),
                     Harbor.wood.opacity(0.8))
        }
    }
}

/// A boat hull seen from above, bow at the top.
struct HullShape: Shape {
    func path(in rect: CGRect) -> Path {
        func p(_ a: CGFloat, _ c: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + c * rect.width, y: rect.minY + a * rect.height)
        }
        var path = Path()
        path.move(to: p(0.0, 0.5))
        path.addQuadCurve(to: p(0.45, 1.0), control: p(0.08, 1.0))
        path.addLine(to: p(0.9, 0.96))
        path.addQuadCurve(to: p(0.9, 0.04), control: p(1.02, 0.5))
        path.addLine(to: p(0.45, 0.0))
        path.addQuadCurve(to: p(0.0, 0.5), control: p(0.08, 0.0))
        path.closeSubpath()
        return path
    }
}
