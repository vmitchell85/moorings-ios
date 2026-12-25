import SwiftUI

enum Theme {
    static let night = Color(red: 0.04, green: 0.13, blue: 0.12)
    static let pine = Color(red: 0.07, green: 0.36, blue: 0.22)
    static let pineLight = Color(red: 0.16, green: 0.55, blue: 0.32)
    static let berry = Color(red: 0.78, green: 0.13, blue: 0.18)
    static let gold = Color(red: 1.0, green: 0.80, blue: 0.25)
    static let snow = Color(red: 0.96, green: 0.97, blue: 1.0)
    static let frost = Color(red: 0.86, green: 0.91, blue: 0.95)
}

/// Deep green night sky with gently falling snow.
struct SnowBackground: View {
    private struct Flake {
        let x: Double, speed: Double, size: Double, drift: Double, phase: Double
    }

    private let flakes: [Flake] = {
        var rng = SystemRandomNumberGenerator()
        return (0..<70).map { _ in
            Flake(x: .random(in: 0...1, using: &rng), speed: .random(in: 0.02...0.06, using: &rng),
                  size: .random(in: 1.5...4, using: &rng), drift: .random(in: 6...20, using: &rng),
                  phase: .random(in: 0...1, using: &rng))
        }
    }()

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.night, Color(red: 0.05, green: 0.22, blue: 0.17)],
                           startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                Canvas { gc, size in
                    let t = context.date.timeIntervalSinceReferenceDate
                    for f in flakes {
                        let y = (f.phase + t * f.speed).truncatingRemainder(dividingBy: 1) * (size.height + 20) - 10
                        let x = f.x * size.width + sin(t * 0.6 + f.phase * 6) * f.drift
                        gc.fill(Path(ellipseIn: CGRect(x: x, y: y, width: f.size, height: f.size)),
                                with: .color(.white.opacity(0.55)))
                    }
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// A gold star.
struct StarGlyph: View {
    var size: CGFloat
    var color: Color = Theme.gold

    var body: some View {
        Image(systemName: "star.fill")
            .font(.system(size: size * 0.78))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.7), radius: size * 0.1)
            .overlay(Image(systemName: "star").font(.system(size: size * 0.78)).foregroundStyle(.orange.opacity(0.6)))
            .frame(width: size, height: size)
    }
}

/// A double star piece: two stars on one tile covering two cells.
struct DoubleStarGlyph: View {
    var size: CGFloat
    var vertical = false

    var body: some View {
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            StarGlyph(size: size * 0.8)
            StarGlyph(size: size * 0.8)
        }
        .padding(size * 0.08)
        .background(RoundedRectangle(cornerRadius: size * 0.25).fill(Theme.gold.opacity(0.18)))
        .overlay(RoundedRectangle(cornerRadius: size * 0.25).strokeBorder(Theme.gold, lineWidth: 1.5))
    }
}

/// A Christmas tree: three stacked tiers on a trunk, with a few baubles.
struct TreeGlyph: View {
    var size: CGFloat

    var body: some View {
        Canvas { gc, canvas in
            let w = canvas.width, h = canvas.height
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * w, y: y * h) }
            gc.fill(Path(CGRect(x: 0.44 * w, y: 0.76 * h, width: 0.12 * w, height: 0.14 * h)),
                    with: .color(Color(red: 0.45, green: 0.27, blue: 0.13)))
            let tiers: [(top: CGFloat, bottom: CGFloat, half: CGFloat)] =
                [(0.08, 0.40, 0.22), (0.26, 0.60, 0.30), (0.44, 0.80, 0.38)]
            for (i, tier) in tiers.enumerated().reversed() {
                var path = Path()
                path.move(to: p(0.5, tier.top))
                path.addLine(to: p(0.5 + tier.half, tier.bottom))
                path.addQuadCurve(to: p(0.5 - tier.half, tier.bottom), control: p(0.5, tier.bottom + 0.05))
                path.closeSubpath()
                gc.fill(path, with: .color(i == 0 ? Theme.pineLight : i == 1 ? Color(red: 0.11, green: 0.46, blue: 0.27) : Theme.pine))
            }
            for (x, y, color) in [(0.42, 0.36, Theme.berry), (0.6, 0.53, Theme.gold), (0.38, 0.7, Theme.gold), (0.66, 0.74, Theme.berry)] {
                gc.fill(Path(ellipseIn: CGRect(x: x * w - 0.035 * w, y: y * h - 0.035 * h, width: 0.07 * w, height: 0.07 * h)),
                        with: .color(color))
            }
        }
        .frame(width: size, height: size)
    }
}

struct FestiveButtonStyle: ButtonStyle {
    var color: Color = Theme.berry
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 12)
            .padding(.horizontal, 20)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.25)))
    }
}
