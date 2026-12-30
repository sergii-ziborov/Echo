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

/// The recorded player point is the lead reindeer's chest. Each pair is
/// towed by the one in front of it, and the sleigh follows the last pair.
/// Offsets are local to the lead. Watch and phone use the same 60 Hz rig.
struct FlightHarness {
    static let leader = 8
    static let watchScale = 1.15
    // Replays have a shorter tow. Their Santa can meet the live Santa,
    // so the simulation and artwork must agree about this scale.
    static let echoScale = 0.72
    static func width(_ i: Int) -> Double { i == leader ? 79 : 65 }
    private static let offsets = [0.0, 2.23, 4.97, 1.16, 3.72, 5.94, 2.65, 4.34, 0.54]
    // Link zero connects the bow to the back pair. Link four ends at the lead.
    private static let spans = [83.0, 52.0, 52.0, 52.0, 58.0]

    static func stride(_ i: Int, phase: Double) -> Double {
        phase + offsets[i] + 0.13 * sin(phase * 0.31 + Double(i) * 3.74)
    }

    struct Runner {
        var center: Vec2
        var heading: Double
        var stride: Double
        var roll: Double
    }

    private(set) var bearings: [Double]
    private(set) var heading: Double
    private(set) var hullCourse: Double
    private(set) var speed = 0.0
    private(set) var bank = 0.0
    private(set) var lean = 0.0
    private(set) var phase = 0.0
    private(set) var tick = 0
    private var lastTurn = 1.0
    private var turnRate = 0.0
    private let departure: Double
    private let launch: [Double]
    private let scale: Double
    private let origin: Vec2?
    private var trace = [Knot]()
    private var chain = [Vec2]()
    private struct Knot {
        let position: Vec2
        let distance: Double
    }

    private static func unit(_ angle: Double) -> Vec2 {
        Vec2(x: cos(angle), y: sin(angle))
    }

    /// At the clock the team is already hitched. Find the gentlest arc
    /// that fits the entire team behind a lead aimed at the first delivery.
    private static func berth(at point: Vec2, toward aim: Double, scale: Double) -> [Double] {
        var best = [Double](repeating: aim, count: spans.count)
        var score = Double.infinity
        for bend in -12...12 {
            for bias in -6...6 {
                let turn = Double(bend) * 0.046
                let initial = Double(bias) * 0.14
                var cost = 4 * turn * turn + initial * initial
                if cost >= score { continue }
                var p = point
                var angles = best
                for i in spans.indices.reversed() {
                    angles[i] = aim + initial + turn * (4.5 - Double(i))
                    p = p - unit(angles[i]) * (spans[i] * scale)
                    let safe = City.bounds.expanded(-(i == 0 ? 64 : 52) * scale)
                    cost += p.distance(to: safe.closestPoint(to: p))
                }
                if cost < score { score = cost; best = angles }
            }
        }
        return best
    }

    init(departure: Double, origin: Vec2? = nil, scale: Double = 1) {
        self.origin = origin
        self.departure = departure
        self.scale = scale
        launch = origin.map { Self.berth(at: $0, toward: departure, scale: scale) }
            ?? Array(repeating: departure, count: Self.spans.count)
        heading = departure
        bearings = launch
        hullCourse = launch[0]
        resetTrace()
    }

    /// Leave one sample at each launch hitch. The track moves by distance,
    /// not by wall time, so a stop, a star and a rewind all keep the same tow.
    private mutating func resetTrace() {
        guard let origin else { return }
        var point = origin
        var distance = 0.0
        trace = [Knot(position: origin, distance: 0)]
        for i in launch.indices.reversed() {
            point = point - Self.unit(launch[i]) * (Self.spans[i] * scale)
            distance -= Self.spans[i] * scale
            trace.append(Knot(position: point, distance: distance))
        }
        trace.reverse()
        chain = trace.map { ($0.position - origin) / scale }
    }

    /// Follow the actual curved route instead of towing the tail in a
    /// straight line across a corner. Retain just one team length of track.
    private mutating func followTrace(to point: Vec2, length: Double) {
        let distance = trace[trace.count - 1].distance + length
        // Bound the number of points even when a tower leaves subpixel motion.
        if trace.count > 2 && distance - trace[trace.count - 2].distance < 7 {
            trace.removeLast()
        }
        trace.append(Knot(position: point, distance: distance))
        var cursor = trace.count - 1
        var behind = 0.0
        for i in Self.spans.indices.reversed() {
            behind += Self.spans[i] * scale
            let at = distance - behind
            while cursor > 1, trace[cursor - 1].distance > at { cursor -= 1 }
            let a = trace[cursor - 1], b = trace[cursor]
            let u = min(1, max(0, (at - a.distance) / (b.distance - a.distance)))
            chain[i] = (a.position.lerp(b.position, u) - point) / scale
            let axis = chain[i + 1] - chain[i]
            if axis.length > 8 {
                let diff = atan2(axis.y, axis.x) - bearings[i]
                let bend = atan2(sin(diff), cos(diff))
                bearings[i] += min(0.15, max(-0.15, bend))
            }
        }
        if cursor > 1 { trace.removeFirst(cursor - 1) }
    }

    private func link(_ i: Int) -> Vec2 { Self.unit(bearings[i]) * Self.spans[i] }

    var seat: Vec2 { chain.first ?? bearings.indices.reduce(Vec2.zero) { $0 - link($1) } }
    var seatOffset: Vec2 { seat * scale }
    var towLength: Double { Self.spans.reduce(0, +) * scale }

    /// The next stretch of Santa's path is already recorded behind the lead.
    /// Project by distance along the traces, including turns and hairpins.
    func futureSeat(after advance: Double) -> Vec2? {
        guard let last = trace.last, advance <= towLength else { return nil }
        let target = last.distance - towLength + advance
        for i in 1..<trace.count where trace[i].distance >= target {
            let a = trace[i - 1], b = trace[i]
            let u = max(0, (target - a.distance) / (b.distance - a.distance))
            return a.position.lerp(b.position, u)
        }
        return last.position
    }

    /// Midpoints of the four pairs along the actual, possibly folded path.
    /// Decorative hoof and head motion must not change collision outcomes.
    func pairOffset(_ row: Int) -> Vec2 { chain[row + 1] * scale }

    /// Restore all five joints and, when needed, the trail behind the seat.
    mutating func follow(_ path: [Vec2], through end: Int, onStep: (Int, Vec2) -> Void = { _, _ in }) {
        guard path.indices.contains(end) else { return }
        if end < tick {
            resetTrace()
            bearings = launch
            heading = departure
            hullCourse = launch[0]
            speed = 0
            bank = 0
            lean = 0
            phase = 0
            tick = 0
            lastTurn = 1
            turnRate = 0
        }
        while tick < end {
            advance(by: path[tick + 1] - path[tick], near: path[tick + 1])
            onStep(tick, seatOffset)
        }
    }

    mutating func advance(by delta: Vec2, near point: Vec2? = nil) {
        tick += 1
        let length = delta.length
        let pace = min(1.35, length / 4.33)
        lean += (min(1, max(-1, (pace - speed) * 1.9)) - lean) * 0.24
        speed += (pace - speed) * (pace > speed ? 0.23 : 0.14)
        phase += 0.032 + speed * (0.194 + 0.025 * abs(bank))
        guard length > 0.02 else {
            turnRate *= 0.63
            bank *= 0.84
            return
        }
        let difference = atan2(delta.y, delta.x) - heading
        var arc = atan2(sin(difference), cos(difference))
        if abs(arc) > .pi - 0.08 { arc = lastTurn * abs(arc) }
        if abs(arc) > 0.05 { lastTurn = arc < 0 ? -1 : 1 }
        let desired = min(0.18, max(-0.18, arc * 0.35))
        turnRate += (desired - turnRate) * 0.52
        heading += turnRate

        if let previous = trace.last {
            followTrace(to: point ?? (previous.position + delta), length: length)
        } else {
            tow(by: delta, near: point)
        }
        let drift = bearings[0] - hullCourse
        hullCourse += min(0.125, max(-0.125, drift * 0.39))
        let rear = bearings[2] - hullCourse, front = bearings[4] - bearings[2]
        let curve = atan2(sin(rear), cos(rear)) * 1.08 + atan2(sin(front), cos(front)) * 0.34
        bank += (min(1, max(-1, curve)) - bank) * 0.23
    }

    // Free-standing menu illustrations have no recorded map path.
    private mutating func tow(by delta: Vec2, near point: Vec2?) {
        // Move only the lead directly. Reproject each trailing axle onto
        // the circle around its new hitch and pass that displacement back.
        // A small steering term breaks the deadlock of a straight reversal.
        var pull = delta / scale
        var front = heading
        var pivot = point
        for row in bearings.indices.reversed() {
            let old = bearings[row]
            let arm = link(row)
            let along = cos(old) * pull.x + sin(old) * pull.y
            let across = cos(old) * pull.y - sin(old) * pull.x
            let tow = atan2(across, Self.spans[row] + along)
            let gap = front - old
            let steer = (gap - min(0.48, max(-0.48, gap))) * 0.10
            // Limit rotation after tension is applied. A hard correction
            // before the next joint can otherwise whip the whole rear pair.
            let limit = row == 4 ? 0.10 : 0.08
            let flex = row == 4 ? 1.48 : 0.58
            var bend = max(gap - flex, min(gap + flex, tow + steer))
            if let hitch = pivot {
                // Near an edge let the outer trace tuck in, without
                // pulling the lead away from the player's target.
                let radius = Self.spans[row] * scale
                let behind = hitch - Self.unit(old + bend) * radius
                let safe = City.bounds.expanded(-(row == 0 ? 59 : 63) * scale)
                let push = safe.closestPoint(to: behind) - behind
                let lateral = push.x * sin(old) - push.y * cos(old)
                let bias = min(0.045, max(-0.045, lateral * 0.52 / radius))
                bend = max(gap - 0.24 - flex, min(gap + 0.24 + flex, bend + bias))
            }
            bearings[row] = old + max(-limit, min(limit, bend))
            if let hitch = pivot { pivot = hitch - link(row) * scale }
            pull = pull + arm - link(row)
            front = bearings[row]
        }
    }

    func runners(phase gait: Double, reduced: Bool) -> [Runner] {
        let pace = reduced ? 0 : speed
        let bend = reduced ? 0 : bank
        var result = [Runner]()
        result.reserveCapacity(9)
        var center = seat
        for row in 0...4 {
            center = chain.isEmpty ? center + link(row) : chain[row + 1]
            let turn = row < 4 ? bearings[row + 1] - bearings[row] : 0
            let bendAngle = atan2(sin(turn), cos(turn))
            let angle = row == 4 ? heading : bearings[row] + bendAngle * 0.5
            let forward = Self.unit(angle)
            let normal = Vec2(x: -forward.y, y: forward.x)
            for slot in 0..<(row == 4 ? 1 : 2) {
                let i = row * 2 + slot
                let step = Self.stride(i, phase: gait)
                let sign = slot == 0 ? 1.0 : -1.0
                let lift = reduced ? 0 : (1.05 + pace * 3.35) * cos(step - 0.26)
                let surge = reduced ? 0 : (0.75 + pace * 2.1) * sin(step - 0.48)
                // Inside runners shorten their line when the adjacent
                // traces fold into a bend. Keep their antlers apart.
                let tuck = min(6.0, max(0, sign * turn - 0.30) * 17)
                let spread = 27.5 - Double(row) * 0.85 - sign * bend * 2.0 - tuck
                let drift = reduced ? 0 : 1.25 * sin(0.39 * gait + Double(i) * 1.79)
                let p = center + normal * (sign * spread + drift)
                    + forward * (sign * 3.5 + surge) + Vec2(x: 0, y: lift)
                let roll = reduced ? 0 : 0.065 * sin(step + 0.2) * cos(angle) + 0.07 * bend
                result.append(Runner(center: i == Self.leader ? .zero : p, heading: angle, stride: step, roll: roll))
            }
        }
        return result
    }
}
