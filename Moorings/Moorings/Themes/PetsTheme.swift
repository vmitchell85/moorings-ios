import SwiftUI

/// A sunny backyard: doghouses, puppies, and dogs stretched out asleep.
private enum Yard {
    static let ink = Color(hex: 0x3B2A20)
    static let coats: [(fur: Color, ears: Color)] = [
        (Color(hex: 0xE0A96D), Color(hex: 0x9C5F2E)),
        (Color(hex: 0xF5EFE6), Color(hex: 0x7A6A5C)),
        (Color(hex: 0x8A7F76), Color(hex: 0x4A423C)),
    ]
    static let house = Color(hex: 0xE2513C)
    static let roof = Color(hex: 0x3D7CC9)
    static let sad = Color(hex: 0x4FA3F7)
}

extension Palette {
    static let pets = Palette(
        scheme: .light, text: Yard.ink, mutedText: Color(hex: 0x6B5446), card: Color(hex: 0xFFFBF2),
        board: Color(hex: 0x5DA9E9), frame: Color(hex: 0x2F7CC4), cell: Color(hex: 0xFFF2DA), fixedCell: Color(hex: 0xFFE0B5),
        mistakeCell: Color(hex: 0xFFCFC9), mark: Yard.ink.opacity(0.4),
        accent: Color(hex: 0xFF8A3D), onAccent: .white, button: Color(hex: 0x3D9BE9), onButton: .white,
        alert: Color(hex: 0xE8453C), accentText: Color(hex: 0xC2560F))
}

struct PetsArt: ThemeArt {
    var backgroundColors: [Color] { [Color(hex: 0xCDEBFF), Color(hex: 0xFFF6E0), Color(hex: 0xFFE7C2)] }

    /// Scattered paw prints.
    func drawBackground(_ gc: inout GraphicsContext, size: CGSize, time: Double) {
        let columns = 6, rows = Int(size.height / 110) + 1
        for r in 0...rows {
            for c in 0..<columns {
                let i = r * columns + c
                let x = (CGFloat(c) + 0.5 + (r.isMultiple(of: 2) ? 0.25 : -0.25)) / CGFloat(columns) * size.width
                let y = (CGFloat(r) + 0.5) * 110 + (noise(i, 1) - 0.5) * 30
                var paw = gc
                paw.translateBy(x: x, y: y)
                paw.rotate(by: .degrees(noise(i, 2) * 50 - 25))
                let color = Color(hex: 0xE3B98A).opacity(0.35)
                paw.paint(Path(ellipseIn: CGRect(x: -9, y: -3, width: 18, height: 15)), color)
                for (dx, dy) in [(-11.0, -10.0), (-4.0, -15.0), (4.0, -15.0), (11.0, -10.0)] {
                    paw.paint(Path(ellipseIn: CGRect(x: dx - 3.5, y: dy - 3.5, width: 7, height: 7)), color)
                }
            }
        }
    }

    /// A red doghouse with a blue roof and a bone over the door.
    func drawFixed(_ gc: inout GraphicsContext, _ p: Pen) {
        gc.paint(p.oval(0.14, 0.82, 0.72, 0.1), .black.opacity(0.15))
        gc.paint(p.box(0.2, 0.42, 0.6, 0.44, r: 0.03), Yard.house)
        gc.paint(p.poly([(0.5, 0.12), (0.9, 0.46), (0.1, 0.46)]), Yard.roof)
        gc.paint(p.poly([(0.5, 0.12), (0.9, 0.46), (0.78, 0.46), (0.5, 0.22)]), Color(hex: 0x2C63A8))
        var door = Path()
        door.move(to: p.pt(0.36, 0.86))
        door.addLine(to: p.pt(0.36, 0.64))
        door.addQuadCurve(to: p.pt(0.64, 0.64), control: p.pt(0.5, 0.46))
        door.addLine(to: p.pt(0.64, 0.86))
        door.closeSubpath()
        gc.paint(door, Yard.ink)
        gc.paint(p.box(0.42, 0.37, 0.16, 0.04, r: 0.02), .white)
        for (x, y) in [(0.42, 0.37), (0.42, 0.41), (0.58, 0.37), (0.58, 0.41)] as [(CGFloat, CGFloat)] {
            gc.paint(p.circle(x, y, 0.025), .white)
        }
    }

    /// A puppy's face with floppy ears; a mistake makes it sad, with a tear.
    func drawSingle(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let coat = Yard.coats[look.variant % 3]
        let head = p.circle(0.5, 0.52, 0.3)
        gc.shadow(head, p, opacity: 0.15)
        gc.paint(p.oval(0.12, 0.3, 0.2, 0.42), coat.ears)
        gc.paint(p.oval(0.68, 0.3, 0.2, 0.42), coat.ears)
        gc.paint(head, coat.fur)
        gc.stroke(head, with: .color(coat.ears.opacity(0.6)), lineWidth: p.u(0.025))
        if look.variant % 3 == 1 { gc.paint(p.oval(0.54, 0.3, 0.2, 0.2), coat.ears.opacity(0.6)) }
        gc.paint(p.oval(0.36, 0.56, 0.28, 0.22), .white.opacity(0.55))
        for x in [0.4, 0.6] as [CGFloat] {
            gc.paint(p.circle(x, 0.46, 0.045), Yard.ink)
            gc.paint(p.circle(x + 0.015, 0.445, 0.015), .white)
        }
        gc.paint(p.oval(0.44, 0.56, 0.12, 0.08), Yard.ink)
        if look.mistake {
            var frown = Path()
            frown.move(to: p.pt(0.42, 0.72))
            frown.addQuadCurve(to: p.pt(0.58, 0.72), control: p.pt(0.5, 0.64))
            gc.line(frown, Yard.ink, p.u(0.025))
            gc.paint(p.drop(0.33, 0.62, width: 0.07, height: 0.1), Yard.sad)
        } else {
            var smile = Path()
            smile.move(to: p.pt(0.42, 0.66))
            smile.addQuadCurve(to: p.pt(0.5, 0.67), control: p.pt(0.46, 0.7))
            smile.addQuadCurve(to: p.pt(0.58, 0.66), control: p.pt(0.54, 0.7))
            gc.line(smile, Yard.ink, p.u(0.025))
            gc.paint(p.box(0.46, 0.67, 0.08, 0.09, r: 0.04), Color(hex: 0xF57C9A))
        }
    }

    /// A dog stretched out asleep, head at the top, tail at the bottom.
    func drawDouble(_ gc: inout GraphicsContext, _ p: Pen, _ look: Look) {
        let coat = Yard.coats[look.variant % 3]
        let k = p.w / p.h
        let body = p.box(0.22, 0.28, 0.56, 0.56, r: 0.28)
        gc.shadow(body, p, opacity: 0.15)
        // Paws stretched forward and back, then the tail.
        for (x, y) in [(0.16, 0.34), (0.7, 0.34), (0.16, 0.78), (0.7, 0.78)] as [(CGFloat, CGFloat)] {
            gc.paint(p.oval(x, y, 0.14, 0.09 * 2 * k), coat.fur)
        }
        gc.line(p.poly([(0.5, 0.82), (0.56, 0.9), (0.5, 0.96)], closed: false), coat.ears, p.u(0.07))
        gc.paint(body, coat.fur)
        gc.stroke(body, with: .color(coat.ears.opacity(0.6)), lineWidth: p.u(0.025))
        gc.paint(p.box(0.36, 0.4, 0.28, 0.3, r: 0.14), coat.ears.opacity(0.35))
        // Head.
        let headY: CGFloat = 0.2
        gc.paint(p.oval(0.16, headY - 0.04 * 2 * k, 0.18, 0.22 * 2 * k), coat.ears)
        gc.paint(p.oval(0.66, headY - 0.04 * 2 * k, 0.18, 0.22 * 2 * k), coat.ears)
        gc.paint(p.circle(0.5, headY, 0.26), coat.fur)
        gc.stroke(p.circle(0.5, headY, 0.26), with: .color(coat.ears.opacity(0.6)), lineWidth: p.u(0.025))
        for x in [0.4, 0.6] as [CGFloat] {
            var lid = Path()
            lid.move(to: p.pt(x - 0.06, headY - 0.01 * 2 * k))
            lid.addQuadCurve(to: p.pt(x + 0.06, headY - 0.01 * 2 * k), control: p.pt(x, headY + 0.05 * 2 * k))
            gc.line(lid, Yard.ink, p.u(0.03))
        }
        gc.paint(p.oval(0.44, headY + 0.07 * 2 * k, 0.12, 0.07 * 2 * k), Yard.ink)
        if look.mistake {
            gc.paint(p.drop(0.32, headY + 0.12 * 2 * k, width: 0.07, height: 0.1 * 2 * k), Yard.sad)
        }
    }
}
