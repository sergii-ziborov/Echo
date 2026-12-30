import Foundation

private extension Vec2 {
    func dot(_ other: Vec2) -> Double { x * other.x + y * other.y }
}

/// Each segment carries its share of the original tick, including any time
/// spent stationary against a tower. Moving hazards advance during that time.
struct FlightSegment {
    var start: Vec2
    var end: Vec2
    var lower: Double
    var upper: Double

    /// First contact in global tick time, using relative motion for traffic.
    func entry(_ a: Vec2, _ b: Vec2, radius: Double) -> Double? {
        let p = start - a.lerp(b, lower)
        let q = end - a.lerp(b, upper)
        guard let u = Self.entry(p, q - p, radius) else { return nil }
        return lower + u * (upper - lower)
    }

    private static func entry(_ p: Vec2, _ motion: Vec2, _ radius: Double) -> Double? {
        let c = p.lengthSquared - radius * radius
        if c <= 1e-8 { return 0 }
        let b = p.dot(motion)
        guard b < 0 else { return nil }
        let d = b * b - motion.lengthSquared * c
        guard d >= -1e-8 else { return nil }
        let u = c / (-b + sqrt(max(d, 0)))
        return u <= 1 + 1e-10 ? min(1, u) : nil
    }

    static func path(from origin: Vec2, by desired: Vec2, around towers: [Landmark]) -> [Self] {
        var p = origin
        var delta = desired
        var t = 0.0
        var result: [Self] = []
        var corrections = 0
        for _ in 0..<2 {
            var first: (fraction: Double, center: Vec2)?
            for tower in towers {
                let offset = p - tower.position
                guard offset.dot(delta) < -1e-8,
                      let f = entry(offset, delta, tower.radius + FlightWorld.coreRadius),
                      f < (first?.fraction ?? 1) else { continue }
                first = (f, tower.position)
            }
            guard let hit = first else { break }
            corrections += 1
            let contact = p + delta * hit.fraction
            let endTime = t + (1 - t) * hit.fraction
            if endTime > t { result.append(Self(start: p, end: contact, lower: t, upper: endTime)) }
            let n = (contact - hit.center).normalized()
            let remainder = delta * (1 - hit.fraction)
            delta = remainder - n * remainder.dot(n)
            p = contact
            t = endTime
        }
        // After two corrections, a third blocking surface consumes the rest of this tick.
        if corrections == 2, towers.contains(where: { tower in
            let offset = p - tower.position
            return offset.dot(delta) < -1e-8 && entry(offset, delta, tower.radius + FlightWorld.coreRadius) != nil
        }) { delta = .zero }
        let end = City.movementBounds.closestPoint(to: p + delta)
        result.append(Self(start: p, end: end, lower: t, upper: 1))
        return result
    }

    func location(at u: Double) -> Vec2 {
        guard upper > lower else { return end }
        return start.lerp(end, min(1, max(0, (u - lower) / (upper - lower))))
    }

    /// Scan both outer runners against the finite lip, in roof-local coordinates.
    func touchesEave(_ house: House, until time: Double) -> Bool {
        let movement = location(at: time) - start
        let length = movement.length
        let duration = min(upper, time) - lower
        guard duration > 0, length >= 140 * duration / 60 else { return false }
        let direction = movement / length
        guard abs(direction.dot(house.tangent)) >= 0.8191520443 else { return false } // cos(35°)
        let side = Vec2(x: -direction.y, y: direction.x) * FlightWorld.coreRadius
        let (a, b) = house.eaveSegment
        for runner in [start + side, start - side] {
            let to = runner + movement
            if runner.distance(toSegmentFrom: a, to: b) <= 14 ||
                to.distance(toSegmentFrom: a, to: b) <= 14 ||
                a.distance(toSegmentFrom: runner, to: to) <= 14 ||
                b.distance(toSegmentFrom: runner, to: to) <= 14 { return true }
        }
        return false
    }
}

struct AircraftImpact: Equatable {
    let flightID: Int
    let kind: AircraftKind
    let position: Vec2
}

struct FlightContact {
    enum Kind: Equatable {
        case house(Int), hazard(FlightCrash, AircraftImpact? = nil), star, pickup(FlightTreat), rescue(Int)
        var priority: Int {
            switch self {
            case .house(let id): id
            case .pickup: 61
            case .rescue: 62
            case .hazard: 64
            case .star: 65
            }
        }
    }

    let time: Double
    let kind: Kind
    var santaImpact: Vec2? = nil

    /// Resolve a tie cluster relative to its earliest member. Approximate
    /// comparisons must not be used as a sort predicate (non-transitive).
    static func ordered(_ contacts: [Self]) -> [Self] {
        guard contacts.count > 1 else { return contacts }
        var sorted = contacts.sorted { $0.time < $1.time }
        var first = 0
        while first < sorted.count {
            var end = first + 1
            while end < sorted.count && sorted[end].time - sorted[first].time <= 1e-6 { end += 1 }
            sorted[first..<end].sort { $0.kind.priority < $1.kind.priority }
            first = end
        }
        return sorted
    }
}
