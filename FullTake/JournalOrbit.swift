import SwiftUI

struct JournalOrbit: View {
    let mode: JournalArchiveMode
    let motion: JournalOrbitMotion?
    let onAdvance: () -> Void

    var body: some View {
        Button(action: onAdvance) {
            TimelineView(.animation(paused: motion?.settlement == nil)) { timeline in
                let transition = motion?.transition ?? JournalOrbitTransition(from: mode, to: mode, direction: 0)
                let progress = motion?.progress(at: timeline.date) ?? 0
                let track = transition.track(at: progress)

                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in
                        track.draw(in: context)
                    }
                    ForEach(transition.planets(at: progress)) { planet in
                        artwork(for: planet)
                            .rotationEffect(.degrees(planet.rotation))
                            .position(planet.center)
                            .opacity(planet.opacity)
                    }
                }
                .frame(width: 167, height: 56)
                .accessibilityHidden(true)
                .transaction {
                    $0.animation = nil
                    $0.disablesAnimations = true
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换历史视图")
        .accessibilityValue(mode.title)
        .accessibilityIdentifier("journal-orbit")
    }

    @ViewBuilder private func artwork(for planet: JournalOrbitTransition.PlanetPose) -> some View {
        let size = planet.size
        switch planet.body {
        case .earth:
            ZStack(alignment: .topLeading) {
                Image(decorative: "EarthOcean").resizable().frame(width: size, height: size)
                Image(decorative: "EarthLand").resizable().frame(width: size * 1.016, height: size * 0.922)
                    .offset(y: size * 0.078)
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
        case .moon, .sun:
            Image(decorative: planet.body == .moon ? "OrbitMoon" : "OrbitSun")
                .resizable()
                .frame(width: size, height: size)
        }
    }
}

struct JournalOrbitMotion: Equatable {
    struct Settlement: Equatable {
        let startedAt: Date
        let duration: TimeInterval
        let target: CGFloat
    }

    let transition: JournalOrbitTransition
    let initialProgress: CGFloat
    var settlement: Settlement?

    func progress(at date: Date) -> CGFloat {
        guard let settlement else { return initialProgress }
        let elapsed = date.timeIntervalSince(settlement.startedAt) / settlement.duration
        return orbitMix(initialProgress, settlement.target, orbitEase(elapsed))
    }

    func settling(at date: Date, shouldCommit: Bool) -> Self? {
        let current = progress(at: date)
        let target: CGFloat = shouldCommit ? 1 : 0
        guard current != target else { return nil }
        let duration = 0.30 * (0.58 + 0.42 * abs(target - current))
        return Self(transition: transition, initialProgress: current,
                    settlement: Settlement(startedAt: date, duration: duration, target: target))
    }
}

struct JournalOrbitTransition: Equatable {
    enum Body: Hashable { case earth, moon, sun }

    struct PlanetPose: Identifiable {
        struct ID: Hashable {
            let mode: JournalArchiveMode
            let body: Body
        }

        var id: ID { ID(mode: mode, body: body) }
        let mode: JournalArchiveMode
        let body: Body
        let center: CGPoint
        let size: CGFloat
        let rotation: Double
        let opacity: Double
    }

    private struct Planet {
        let body: Body
        let center: CGPoint
        let size: CGFloat
        let foreground: Bool

        init(_ body: Body, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, foreground: Bool = true) {
            self.body = body
            self.center = CGPoint(x: x, y: y)
            self.size = size
            self.foreground = foreground
        }
    }

    let from: JournalArchiveMode
    let to: JournalArchiveMode
    let direction: CGFloat

    private static let poses: [[Planet]] = [
        [Planet(.earth, 114, 27, 34)],
        [Planet(.moon, 132, 23, 25), Planet(.earth, 85, 30, 19, foreground: false)],
        [Planet(.sun, 77, 27, 42), Planet(.earth, 140, 22, 12.5, foreground: false)]
    ]

    func planets(at progress: CGFloat) -> [PlanetPose] {
        if from == to {
            return Self.poses[from.rawValue].map {
                PlanetPose(mode: from, body: $0.body, center: $0.center, size: $0.size, rotation: 0, opacity: 1)
            }
        }

        let progress = orbitClamp(progress)
        // Fade the shared Earth through the handoff so the two static positions never read as two bodies.
        let leavingEarth = orbitEase(1 - progress / 0.54)
        let arrivingEarth = orbitEase((progress - 0.46) / 0.54)
        return movingPlanets(mode: from, offset: direction * progress, amount: progress, earthOpacity: leavingEarth)
            + movingPlanets(mode: to, offset: -direction * (1 - progress), amount: 1 - progress, earthOpacity: arrivingEarth)
    }

    private func movingPlanets(mode: JournalArchiveMode, offset: CGFloat, amount: CGFloat,
                               earthOpacity: CGFloat) -> [PlanetPose] {
        Self.poses[mode.rawValue].map { planet in
            let travel: CGFloat = planet.foreground ? 20 : 9
            let center = CGPoint(x: planet.center.x + offset * travel, y: planet.center.y)
            return PlanetPose(mode: mode, body: planet.body, center: center,
                              size: planet.size * (1 - 0.29 * amount),
                              rotation: offset * (planet.foreground ? 9 : 5),
                              opacity: planet.body == .earth ? earthOpacity : 1 - orbitEase(amount))
        }
    }

    func track(at progress: CGFloat) -> JournalOrbitTrack {
        JournalOrbitTrack(from: from, to: to, progress: orbitClamp(progress), direction: direction)
    }
}

struct JournalOrbitTrack {
    let upper: Path
    let lower: Path
    let closure: CGFloat

    private let arrow: Path
    private let highlight: CGFloat
    private let highlightX: CGFloat

    private struct Cubic {
        let start: CGPoint
        let firstControl: CGPoint
        let secondControl: CGPoint
        let end: CGPoint

        init(_ start: CGPoint, _ firstControl: CGPoint, _ secondControl: CGPoint, _ end: CGPoint) {
            self.start = start
            self.firstControl = firstControl
            self.secondControl = secondControl
            self.end = end
        }

        var reversed: Self { Self(end, secondControl, firstControl, start) }

        func mixed(with other: Self, at progress: CGFloat) -> Self {
            Self(orbitPoint(start, other.start, progress),
                 orbitPoint(firstControl, other.firstControl, progress),
                 orbitPoint(secondControl, other.secondControl, progress),
                 orbitPoint(end, other.end, progress))
        }

        func split() -> [Self] {
            let a = orbitPoint(start, firstControl, 0.5)
            let b = orbitPoint(firstControl, secondControl, 0.5)
            let c = orbitPoint(secondControl, end, 0.5)
            let left = orbitPoint(a, b, 0.5)
            let right = orbitPoint(b, c, 0.5)
            let join = orbitPoint(left, right, 0.5)
            return [Self(start, a, left, join), Self(join, right, c, end)]
        }
    }

    private struct Outline {
        let upper: [Cubic]
        let lower: [Cubic]
    }

    // Four cubic segments on each half let the original day arc open into either ellipse.
    // The day track's second half traces the first in reverse and starts fully transparent.
    private static let outlines: [Outline] = {
        let day = [
            Cubic(CGPoint(x: 82.231, y: 38.3606), CGPoint(x: 81.3186, y: 34.7014),
                  CGPoint(x: 83.816, y: 30.3512), CGPoint(x: 89.1739, y: 26.267)),
            Cubic(CGPoint(x: 89.1739, y: 26.267), CGPoint(x: 94.5317, y: 22.1828),
                  CGPoint(x: 102.311, y: 18.6992), CGPoint(x: 110.8, y: 16.5825)),
            Cubic(CGPoint(x: 110.8, y: 16.5825), CGPoint(x: 119.29, y: 14.4659),
                  CGPoint(x: 127.794, y: 13.8896), CGPoint(x: 134.442, y: 14.9803)),
            Cubic(CGPoint(x: 134.442, y: 14.9803), CGPoint(x: 141.09, y: 16.0711),
                  CGPoint(x: 145.338, y: 18.7396), CGPoint(x: 146.25, y: 22.3989))
        ]
        let month = ellipse(center: CGPoint(x: 91, y: 28), size: CGSize(width: 93, height: 32), tilt: -14)
        let year = ellipse(center: CGPoint(x: 82, y: 28), size: CGSize(width: 124, height: 33), tilt: -8)
        return [Outline(upper: day, lower: day.reversed().map(\.reversed)), month, year]
    }()

    init(from: JournalArchiveMode, to: JournalArchiveMode, progress: CGFloat, direction: CGFloat) {
        let shape = orbitEase(progress)
        let start = Self.outlines[from.rawValue]
        let end = Self.outlines[to.rawValue]
        let upperCurves = zip(start.upper, end.upper).map { $0.mixed(with: $1, at: shape) }
        upper = Self.path(upperCurves)
        lower = Self.path(zip(start.lower, end.lower).map { $0.mixed(with: $1, at: shape) })
        closure = orbitMix(from == .day ? 0 : 1, to == .day ? 0 : 1, shape)
        let tip = upperCurves[0].start
        arrow = Path { path in
            path.move(to: CGPoint(x: tip.x - 2.231, y: tip.y - 3.3606))
            path.addLine(to: CGPoint(x: tip.x + 2.769, y: tip.y - 1.3606))
            path.addLine(to: CGPoint(x: tip.x - 0.231, y: tip.y + 2.6394))
            path.closeSubpath()
        }
        highlight = from == to || progress == 1 ? 0 : 0.24 * sin(.pi * progress)
        highlightX = direction > 0 ? orbitMix(33, 151, progress) : orbitMix(151, 33, progress)
    }

    func draw(in context: GraphicsContext) {
        let ink = Color(rgb: 0xA0917C)
        let line = StrokeStyle(lineWidth: 1, lineCap: .round)
        context.stroke(upper, with: .color(ink), style: line)
        context.stroke(lower, with: .color(ink.opacity(closure)), style: line)
        context.fill(arrow, with: .color(ink.opacity(1 - closure)))
        if highlight > 0 {
            let color = Color(rgb: 0xC17C39)
            let start = CGPoint(x: highlightX - 19, y: 0)
            let end = CGPoint(x: highlightX + 19, y: 0)
            let upperGradient = Gradient(colors: [.clear, color.opacity(highlight), .clear])
            let lowerGradient = Gradient(colors: [.clear, color.opacity(highlight * closure), .clear])
            context.stroke(upper, with: .linearGradient(upperGradient, startPoint: start, endPoint: end), style: line)
            context.stroke(lower, with: .linearGradient(lowerGradient, startPoint: start, endPoint: end), style: line)
        }
    }

    private static func path(_ curves: [Cubic]) -> Path {
        Path { path in
            path.move(to: curves[0].start)
            for curve in curves {
                path.addCurve(to: curve.end, control1: curve.firstControl, control2: curve.secondControl)
            }
        }
    }

    private static func ellipse(center: CGPoint, size: CGSize, tilt: CGFloat) -> Outline {
        // The one-point outline in the source artwork is inset by half a point.
        let xRadius = (size.width - 1) / 2
        let yRadius = (size.height - 1) / 2
        let handle: CGFloat = 0.55228475
        let angle = tilt * .pi / 180
        let sine = sin(angle)
        let cosine = cos(angle)

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            let x = x * xRadius
            let y = y * yRadius
            return CGPoint(x: center.x + x * cosine - y * sine, y: center.y + x * sine + y * cosine)
        }

        let left = point(-1, 0)
        let top = point(0, -1)
        let right = point(1, 0)
        let bottom = point(0, 1)
        let upper = [
            Cubic(left, point(-1, -handle), point(-handle, -1), top),
            Cubic(top, point(handle, -1), point(1, -handle), right)
        ]
        let lower = [
            Cubic(right, point(1, handle), point(handle, 1), bottom),
            Cubic(bottom, point(-handle, 1), point(-1, handle), left)
        ]
        return Outline(upper: upper.flatMap { $0.split() }, lower: lower.flatMap { $0.split() })
    }
}

private func orbitClamp(_ progress: CGFloat) -> CGFloat {
    min(1, max(0, progress))
}

private func orbitEase(_ progress: CGFloat) -> CGFloat {
    let value = orbitClamp(progress)
    return value * value * (3 - 2 * value)
}

private func orbitMix(_ from: CGFloat, _ to: CGFloat, _ progress: CGFloat) -> CGFloat {
    from + (to - from) * progress
}

private func orbitPoint(_ from: CGPoint, _ to: CGPoint, _ progress: CGFloat) -> CGPoint {
    CGPoint(x: orbitMix(from.x, to.x, progress), y: orbitMix(from.y, to.y, progress))
}
