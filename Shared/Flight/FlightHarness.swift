import Foundation

/// A screen-space heading and its nearest rendered orthographic view. At
/// 44 degrees a metre along local Y is shorter on screen than a metre on X.
struct FlightViewAngle {
    static let depth = cos(44.0 * .pi / 180)
    static let height = sin(44.0 * .pi / 180)
    static let interval = Double.pi / 18
    let column: Int
    let mirror: Double
    let residual: Double

    init(_ heading: Double) {
        let x = cos(heading), y = sin(heading)
        let yaw = atan2(y, abs(x) * Self.depth)
        column = min(18, max(0, Int((yaw / Self.interval).rounded()) + 9))
        mirror = x < 0 ? -1 : 1
        let sample = Double(column - 9) * Self.interval
        let angle = atan2(sin(sample) * Self.depth, cos(sample) * mirror)
        residual = atan2(sin(heading - angle), cos(heading - angle))
    }

    /// Convert a point in the Blender model to the sprite's unmirrored local
    /// coordinates. Mirroring and banking happen on the sprite's parent.
    func project(_ x: Double, _ y: Double, _ z: Double, scale: Double) -> Vec2 {
        let yaw = Double(column - 9) * Self.interval
        return Vec2(x: x * cos(yaw) - y * sin(yaw),
                    y: (x * sin(yaw) + y * cos(yaw)) * Self.depth + z * Self.height) * scale
    }
}

/// The player and every echo retain their recorded hit position. Only the
/// articulated rig in front of the seat has inertia. It runs on flight ticks,
/// so changing the display refresh rate cannot change how a turn plays out.
struct FlightHarness {
    static let leader = 8
    static func width(_ i: Int) -> Double { i == leader ? 66 : 58 }
    private static let offsets = [0.0, 2.23, 4.97, 1.16, 3.72, 5.94, 2.65, 4.34, 0.54]
    private static let spans = [80.0, 47.0, 47.0, 47.0, 51.0]
    private static let reach = spans.reduce(0, +)

    static func stride(_ i: Int, phase: Double) -> Double {
        // Different footfalls on either side; the wave starts at the lead.
        return phase + offsets[i] + 0.13 * sin(phase * 0.31 + Double(i) * 3.74)
    }

    struct Runner {
        var center: Vec2
        var heading: Double
        var stride: Double
        var roll: Double
    }

    // Nearest pair to leader. Each angle is continuous through ±π.
    private(set) var bearings = [Double](repeating: 0, count: 5)
    private(set) var heading = 0.0
    private(set) var speed = 0.0
    private(set) var bank = 0.0
    private(set) var lean = 0.0
    private(set) var phase = 0.0
    private(set) var tick = 0
    private var courses: [Double]
    private var turnRate = 0.0
    private var lastTurn = 1.0
    private var intent = 0.0
    private var departure: Double

    /// The front of the sleigh follows the closest pair, while the runners
    /// skid a little to the outside on a hard turn.
    var hullCourse: Double { heading + 0.74 * (courses[0] - heading) }

    init(departure: Double) {
        self.departure = departure
        courses = Array(repeating: departure, count: 5)
        heading = departure
        intent = departure
        for i in bearings.indices { bearings[i] = departure }
    }

    mutating func follow(_ path: [Vec2], through end: Int) {
        guard path.indices.contains(end) else { return }
        if end < tick { self = FlightHarness(departure: departure) }
        while tick < end { advance(by: path[tick + 1] - path[tick], near: path[tick + 1]) }
    }

    // When a straight trace would carry the leader off the map, start
    // rounding the corner. Keep the chosen side through small input jitter.
    private func approach(_ angle: Double, at point: Vec2, scale: Double) -> Double {
        let dx = cos(angle), dy = sin(angle)
        // Leave space for the antlers and a short reaction time. On a
        // watch the look-ahead must still fit on either side of the centre.
        let margin = 48 * scale
        let span = min(Self.reach * scale + 55, City.bounds.width * 0.5 - margin)
        let side = (dx < 0 ? point.x : City.bounds.maxX - point.x) - margin
        let top = (dy < 0 ? point.y : City.bounds.maxY - point.y) - margin
        let clipX = span * abs(dx) > side
        let clipY = span * abs(dy) > top
        if !clipX && !clipY { return angle }
        let x = max(0, min(1, side / span))
        let y = max(0, min(1, top / span))
        let atCorner = x * x + y * y < 1
        if clipX && (!clipY || abs(dx) > abs(dy)) {
            let a = acos(x)
            let up = atCorner ? point.y < City.bounds.center.y :
                (abs(dy) > 0.22 ? dy > 0 : sin(bearings[4]) >= 0)
            return (up ? 1 : -1) * (dx < 0 ? .pi - a : a)
        }
        let a = asin(y)
        let right = atCorner ? point.x < City.bounds.center.x :
            (abs(dx) > 0.22 ? dx > 0 : cos(bearings[4]) >= 0)
        return (dy > 0 ? 1 : -1) * (right ? a : .pi - a)
    }

    mutating func advance(by delta: Vec2, near point: Vec2? = nil, scale: Double = 1) {
        tick += 1
        let length = delta.length
        let pace = min(1.35, length / 4.33)
        lean += (min(1, max(-1, (pace - speed) * 1.9)) - lean) * 0.24
        speed += (pace - speed) * (pace > speed ? 0.23 : 0.14)
        phase += 0.032 + speed * (0.194 + 0.025 * abs(bank))
        if length > 0.02 {
            let aim = atan2(delta.y, delta.x)
            let difference = (point.map { approach(aim, at: $0, scale: scale) } ?? aim) - bearings[4]
            var arc = atan2(sin(difference), cos(difference))
            // The two directions are equivalent on a half-turn. Commit to
            // one side even if the finger jitters along the opposite ray.
            if abs(arc) > .pi - 0.08 { arc = lastTurn * abs(arc) }
            if abs(arc) > 0.05 { lastTurn = arc < 0 ? -1 : 1 }
            intent = bearings[4] + arc
        }
        // Bounded yaw velocity and acceleration keep the leader from
        // sweeping across the map in one frame when the finger doubles back.
        let old = bearings
        let desiredRate = min(0.094, max(-0.094, (intent - bearings[4]) * 0.205))
        turnRate += (desiredRate - turnRate) * 0.34
        bearings[4] += turnRate
        for row in (0..<4).reversed() {
            let difference = bearings[row + 1] - bearings[row]
            bearings[row] += difference * (0.31 + 0.04 * speed)
        }
        heading += (bearings[0] - heading) * 0.31
        bank += (min(1, max(-1, (bearings[3] - heading) * 1.9)) - bank) * 0.22

        // As the hitch bends, its front travels across the map faster than
        // the seat. Face each row into its own arc, excluding hoof bounce.
        var travel = delta
        for row in bearings.indices {
            let bearing = bearings[row]
            let mid = 0.5 * (old[row] + bearing)
            let chord = 2 * Self.spans[row] * sin((bearing - old[row]) * 0.5)
            travel = travel + Vec2(x: -sin(mid), y: cos(mid)) * chord
            let forward = travel.x * cos(bearing) + travel.y * sin(bearing)
            let lateral = travel.y * cos(bearing) - travel.x * sin(bearing)
            let slip = atan2(lateral, max(1.5, forward))
            let aim = bearing + min(1.08, max(-1.08, slip * 0.86))
            let change = (aim - courses[row]) * (0.27 + 0.025 * Double(row))
            courses[row] += min(0.155, max(-0.155, change))
        }
    }

    func runners(phase gait: Double, reduced: Bool) -> [Runner] {
        let pace = reduced ? 0 : speed
        let bend = reduced ? 0 : bank
        var result = [Runner]()
        result.reserveCapacity(9)
        var center = Vec2.zero
        for row in 0...4 {
            let bearing = bearings[row]
            let forward = Vec2(x: cos(bearing), y: sin(bearing))
            let normal = Vec2(x: -forward.y, y: forward.x)
            let compression = 1 - 0.045 * abs(bend) - 0.043 * max(0, 1 - pace)
            center = center + forward * (Self.spans[row] * compression)
            let count = row == 4 ? 1 : 2
            for slot in 0..<count {
                let i = row * 2 + slot
                let side = i == Self.leader ? 0.0 : slot == 0 ? 1.0 : -1.0
                let step = Self.stride(i, phase: gait)
                // The shoulder rises in suspension. A smaller fore/aft surge
                // and a shifting outside trace break the rigid ladder shape.
                let lift = reduced ? 0 : (1.05 + pace * 3.75) * cos(step - 0.26)
                let surge = reduced ? 0 : (0.75 + pace * 2.3) * sin(step - 0.48)
                let spread = 24.6 - Double(row) * 0.85 - side * bend * 2.5
                let drift = reduced ? 0 : 1.35 * sin(0.39 * gait + Double(i) * 1.79)
                let across = normal * (side * spread + drift)
                let stagger = forward * (side * 3.5 + surge)
                let p = center + across + stagger + Vec2(x: 0, y: lift)
                let yaw = courses[row]
                let roll = reduced ? 0 : 0.065 * sin(step + 0.2) * cos(yaw) + 0.07 * bend
                result.append(Runner(center: p, heading: yaw, stride: step, roll: roll))
            }
        }
        return result
    }
}
