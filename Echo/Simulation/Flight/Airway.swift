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
    var endTick: Int { startTick + kind.duration }

    init(_ kind: AircraftKind, at tick: Int, right: Bool, from: Int, to: Int) {
        self.kind = kind
        startTick = tick
        start = Vec2(x: right ? -80 : 1080, y: Double(from))
        end = Vec2(x: right ? 1080 : -80, y: Double(to))
    }

    func point(at tick: Int) -> Vec2 {
        start.lerp(end, Double(tick - startTick) / Double(kind.duration))
    }

    func aircraft(at tick: Int, id: Int) -> Aircraft? {
        guard tick >= startTick - 120, tick <= endTick else { return nil }
        let direction = end - start
        let warning = tick < startTick
        let edge = start + direction * (108.0 / abs(direction.x))
        return Aircraft(id: id, kind: kind, position: warning ? edge : point(at: tick),
                        velocity: direction * (60 / Double(kind.duration)), warning: warning)
    }
}
