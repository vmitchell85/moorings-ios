import SwiftUI

enum Theme {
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

/// Night harbor: navy deepening to teal, with slow swells drifting across.
struct WaterBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.navy, Theme.deep, Color(red: 0.05, green: 0.27, blue: 0.35)],
                           startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(minimumInterval: 1 / 20)) { context in
                Canvas { gc, size in
                    let t = context.date.timeIntervalSinceReferenceDate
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
            }
        }
        .ignoresSafeArea()
    }
}

/// A boat hull seen from above, bow first. `a` runs bow (0) to stern (1); `c` runs across the beam.
struct HullShape: Shape {
    var horizontal = false

    func path(in rect: CGRect) -> Path {
        func p(_ a: CGFloat, _ c: CGFloat) -> CGPoint {
            horizontal ? CGPoint(x: rect.minX + (1 - a) * rect.width, y: rect.minY + c * rect.height)
                       : CGPoint(x: rect.minX + c * rect.width, y: rect.minY + a * rect.height)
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

/// A dinghy (one seat) or a longboat (three seats), drawn as one hull.
struct BoatGlyph: View {
    var width: CGFloat
    var length: CGFloat
    var horizontal = false
    var seats = 1
    var hull: Color = Theme.amber

    var body: some View {
        let beam = width
        ZStack {
            HullShape(horizontal: horizontal)
                .fill(LinearGradient(colors: [hull, Theme.wood],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1.5)
            HullShape(horizontal: horizontal)
                .fill(Theme.cream)
                .padding(beam * 0.16)
            let seatLayout = horizontal ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            seatLayout {
                ForEach(0..<seats, id: \.self) { _ in
                    Spacer(minLength: 0)
                    Capsule().fill(Theme.wood.opacity(0.8))
                        .frame(width: horizontal ? beam * 0.12 : beam * 0.62,
                               height: horizontal ? beam * 0.62 : beam * 0.12)
                }
                Spacer(minLength: 0)
            }
            .padding(horizontal ? .horizontal : .vertical, length * 0.1)
        }
        .frame(width: horizontal ? length : width, height: horizontal ? width : length)
    }
}

/// A red-and-white mooring buoy with a ripple ring.
struct BuoyGlyph: View {
    var size: CGFloat

    var body: some View {
        Canvas { gc, canvas in
            let w = canvas.width
            let center = CGPoint(x: w / 2, y: w / 2)
            func circle(_ r: CGFloat, dx: CGFloat = 0, dy: CGFloat = 0) -> Path {
                Path(ellipseIn: CGRect(x: center.x - r + dx, y: center.y - r + dy, width: 2 * r, height: 2 * r))
            }
            gc.stroke(circle(w * 0.42), with: .color(Theme.teal.opacity(0.35)), lineWidth: w * 0.03)
            gc.stroke(circle(w * 0.34), with: .color(Theme.teal.opacity(0.55)), lineWidth: w * 0.03)
            gc.fill(circle(w * 0.25, dy: w * 0.03), with: .color(.black.opacity(0.15)))
            let ball = circle(w * 0.24)
            gc.fill(ball, with: .color(Theme.coral))
            gc.drawLayer { layer in
                layer.clip(to: ball)
                layer.fill(Path(CGRect(x: 0, y: center.y - w * 0.06, width: w, height: w * 0.12)), with: .color(.white))
            }
            gc.fill(circle(w * 0.06, dx: -w * 0.09, dy: -w * 0.1), with: .color(.white.opacity(0.55)))
        }
        .frame(width: size, height: size)
    }
}

struct HarborButtonStyle: ButtonStyle {
    var color: Color = Theme.teal
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.2)))
    }
}
