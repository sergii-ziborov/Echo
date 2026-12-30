import Foundation

enum AircraftKind: String, Equatable, Sendable {
    case plane, helicopter, biplane, seaplane, jet

    var duration: Int {
        switch self {
        case .plane, .biplane, .seaplane: 300
        case .helicopter: 360
        case .jet: 180
        }
    }
}

struct Aircraft: Identifiable, Equatable, Sendable {
    let id: Int
    let kind: AircraftKind
    let position: Vec2
    let velocity: Vec2
    let warning: Bool
    var decorative: Bool { warning }
}

/// One scheduled pass. The silhouette before departure is never a collider.
struct Airway: Equatable, Sendable {
    let kind: AircraftKind
    let start: Vec2
    let end: Vec2
    let startTick: Int
    private let circleTicks: Int
    var endTick: Int { startTick + kind.duration + circleTicks }

    init(_ kind: AircraftKind, at tick: Int, right: Bool, from: Int, to: Int, circle: Bool = false) {
        self.kind = kind
        startTick = tick
        start = Vec2(x: right ? -80 : 1080, y: Double(from))
        end = Vec2(x: right ? 1080 : -80, y: Double(to))
        circleTicks = kind == .helicopter && circle ? 192 : 0
    }

    /// A single turn tangent to the scheduled crossing. Its radius follows
    /// from cruise speed, so entry and exit share both position and velocity.
    /// Sampling by absolute tick also keeps rewind and route prediction exact.
    private func sample(at tick: Int) -> (point: Vec2, velocity: Vec2) {
        let elapsed = tick - startTick
        let cruise = (end - start) / Double(kind.duration)
        let turn = elapsed - kind.duration / 2
        if turn > 0 && turn < circleTicks {
            let omega = 2 * Double.pi / Double(circleTicks)
            let angle = omega * Double(turn)
            let s = sin(angle), c = cos(angle)
            let normal = Vec2(x: cruise.y, y: -cruise.x)
            let offset = (cruise * s + normal * (1 - c)) / omega
            return (start.lerp(end, 0.5) + offset, (cruise * c + normal * s) * 60)
        }
        let straight = turn >= circleTicks ? elapsed - circleTicks : elapsed
        return (start.lerp(end, Double(straight) / Double(kind.duration)), cruise * 60)
    }

    func point(at tick: Int) -> Vec2 { sample(at: tick).point }

    func aircraft(at tick: Int, id: Int) -> Aircraft? {
        guard tick >= startTick - 120, tick <= endTick else { return nil }
        let direction = end - start
        let warning = tick < startTick
        let edge = start + direction * (108.0 / abs(direction.x))
        let pose = sample(at: tick)
        return Aircraft(id: id, kind: kind, position: warning ? edge : pose.point,
                        velocity: pose.velocity, warning: warning)
    }
}
