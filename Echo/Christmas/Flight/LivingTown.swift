import UIKit
import SpriteKit

/// The background painting and its moving details share a single plan. All
/// positions are in the original world, independent of the camera and clock.
@MainActor
struct TownLayout {
    /// The invisible collision zone stays on the middle roof. The deck sits
    /// lower in the orthographic projection, over two open spans.
    struct CoveredBridge {
        let roof: Vec2
        let size = 236.0
        var center: Vec2 { roof - Vec2(x: 0, y: size * 86 / 384) }
        var waterline: Vec2 { center - Vec2(x: 0, y: size * 110 / 384) }
        var archOffset: Double { size / (5.44 * 1.08) }

        // The little launch threads the inner branch of the Ill. Preserve a
        // point at the actual arch so its motion and the model stay aligned.
        var passage: [Vec2] {
            let arch = waterline - Vec2(x: archOffset, y: 0)
            return [(-34,-145), (-21,-126), (-11,-108), (-4,-89), (0,-68), (1,-43),
                    (1,-21), (0,0), (2,22), (6,42), (8,62), (6,85), (0,110),
                    (-6,135), (-17,160), (-30,182)].map { arch + Vec2(x: $0.0, y: $0.1) }
        }
    }

    struct Lane {
        var points: [Vec2]
        var width: Double

        init(_ points: [Vec2], width: Double, sample: Bool = false) {
            self.width = width
            guard sample, let start = points.first else { self.points = points; return }
            self.points = [start]
            for (a, b) in zip(points, points.dropFirst()) {
                let count = max(1, Int(ceil(a.distance(to: b) / 19)))
                for i in 1...count { self.points.append(a.lerp(b, Double(i) / Double(count))) }
            }
        }

        var path: CGPath {
            let p = CGMutablePath()
            if let first = points.first { p.move(to: first.cg) }
            for point in points.dropFirst() { p.addLine(to: point.cg) }
            return p
        }
    }

    struct Lot {
        var center: Vec2
        var size: Double
        var turn: Double
        var tree: Bool
        var style: Int
        var festive: Bool
        var chimney: Vec2 { center + Vec2(x: -sin(turn) * size * 0.09, y: cos(turn) * size * 0.09) }
    }

    struct Light {
        var point: Vec2
        var reflection: Vec2?
        var color: Int
    }

    private static var recent: TownLayout?
    static func plan(_ city: City) -> TownLayout {
        if let recent, recent.city == city { return recent }
        let layout = TownLayout(city: city)
        recent = layout
        return layout
    }

    let city: City
    let bridge: CoveredBridge?
    let streets: [Lane]
    let bridges: [Lane]
    let crossing: Lane?
    let shore: TownShore
    let water: CGPath
    let lots: [Lot]
    let lamps: [Light]
    let garlands: [(Vec2, Vec2)]
    let trips: [[Vec2]]
    let footpaths: [[Vec2]]
    let boatTrips: [[Vec2]]
    let reflections: [Vec2]
    let tint: Int

    private init(city: City) {
        self.city = city
        let n = city.number
        let center = TownPainting.landmarkPosition(city)
        let crossing = n == 11 ? CoveredBridge(roof: center) : nil
        bridge = crossing
        var random = SplitMix64(seed: city.seed &+ 802)
        func rnd(_ low: Double, _ high: Double) -> Double { Double.random(in: low...high, using: &random) }
        let accent = [
            0x66f5d0,0xff8460,0xfcba52,0x6de3cc,0xef8968,0xc6a3fb,0x89d1fb,0xf3a66b,0xe699a5,0xf8bb82,
            0xc4ebff,0x7de8e0,0xf78547,0xffc468,0xa2e9bd,0xfea688,0xffcf57,0x79d6df,0x5de5cf,0xfaa64a,
            0x80cfea,0xfec554,0x5ae4d5,0xf2c174,0xff784d,0xfd93b6,0x7ff0ce,0xd4afff,0x78dfe4,0xff9c46
        ][n - 1]
        tint = accent
        let district = TownGeography.district(city.id)
        let coast = TownShore(district)
        shore = coast
        water = coast.water
        let roads = district.streets.map { Lane($0.points.map(\.value), width: $0.width, sample: true) }
        streets = roads
        let decks = district.bridges.map { Lane($0.points.map(\.value), width: $0.width) }
        bridges = decks
        let principal = district.crossing.isEmpty ? nil : Lane(district.crossing.map(\.value), width: 30)
        self.crossing = principal
        let spans = decks + [principal].compactMap { $0 }
        let landmarks = [center] + city.landmarks.dropFirst().map(\.position) + Self.otherSites(n)
        // The collision point is high on a tower. Leave the plaza below
        // it free of trees, houses and lanterns, all the way to the steps.
        let plazas = city.landmarks.enumerated().compactMap { index, tower -> Vec2? in
            if index == 0 && principal != nil && n != 29 { return nil }
            return tower.position - Vec2(x: 0, y: 105)
        }
        func clear(_ p: Vec2, near r: Double) -> Bool {
            if p.distance(to: city.arrival) < 76 + r { return false }
            if let star = city.starPosition, p.distance(to: star) < 59 + r { return false }
            if landmarks.contains(where: { $0.distance(to: p) < 98 + r }) { return false }
            if plazas.contains(where: { abs($0.x - p.x) < 98 + r && abs($0.y - p.y) < 54 + r }) { return false }
            for lane in spans {
                for (a, b) in zip(lane.points, lane.points.dropFirst())
                    where p.distance(toSegmentFrom: a, to: b) < lane.width * 0.55 + r { return false }
            }
            return city.houses.allSatisfy { $0.position.distance(to: p) >= 89 + r }
        }
        let visible = AABB(x: -40, y: -114, width: 1080, height: 1728)
        let canvas = AABB(x: -265, y: -455, width: 1530, height: 2410)
        var roadPaths = [[Vec2]]()
        var walks = [[Vec2]]()
        var canals = district.boats.map { $0.map(\.value) }
        if let crossing { canals.insert(crossing.passage, at: 0) }
        var lights = [Light]()
        var wires = [(Vec2, Vec2)]()
        var sparkles = [Vec2]()
        var buildings = [Lot]()
        func collect(_ lane: Lane) {
            var segment = [Vec2]()
            func finish() {
                if segment.count > 5, let track = TownTrack(segment), track.length > 99 {
                    if lane.width <= 16 { walks.append(segment) }
                    else { roadPaths.append(segment) }
                }
            }
            for p in lane.points {
                // Includes the widest bus and the second walker in a pair.
                if visible.contains(p), clear(p, near: 8), coast.dry(p, radius: 38) {
                    // A divided road may double back at a tile seam or
                    // traffic island. End the trip before a near U-turn.
                    if segment.count >= 2 {
                        let last = segment[segment.count - 1]
                        let incoming = (last - segment[segment.count - 2]).normalized()
                        let outgoing = (p - last).normalized()
                        if (incoming + outgoing).lengthSquared < 0.65 {
                            finish()
                            segment = [last]
                        }
                    }
                    segment.append(p)
                } else if !segment.isEmpty {
                    finish()
                    segment.removeAll(keepingCapacity: true)
                }
            }
            finish()
        }
        // Sample both sides of each quay. Even-odd membership selects the
        // correct bank even on islands, junctions and harbour peninsulas.
        for ring in district.rings {
            let vertices = ring.map(\.value)
            guard let last = vertices.last else { continue }
            let points = Lane([last] + vertices, width: 0, sample: true).points
            for (a, b) in zip(points, points.dropFirst()) {
                let p = a.lerp(b, 0.5)
                guard canvas.contains(p), a.distance(to: b) >= 4 else { continue }
                let v = (b - a).normalized()
                let side = Vec2(x: -v.y, y: v.x)
                let normal = coast.water.contains((p + side * 3).cg, using: .evenOdd) ? side : side * -1
                let lamp = p - normal * 23, reflection = p + normal * 18
                guard coast.water.contains(reflection.cg, using: .evenOdd) else { continue }
                if visible.contains(p), random.next().isMultiple(of: 3) { sparkles.append(reflection) }
                if clear(lamp, near: 11), coast.dry(lamp, radius: 18),
                   lights.allSatisfy({ $0.point.distance(to: lamp) > 82 }) {
                    lights.append(Light(point: lamp, reflection: reflection,
                                        color: random.next() % 9 == 0 ? accent : 0xffbb62))
                }
            }
        }
        for road in roads {
            collect(road)
            let points = road.points
            let spacing = n == 29 ? 3 : 4
            for j in stride(from: 1, to: points.count, by: spacing) {
                let p = points[j]
                guard canvas.contains(p) else { continue }
                let v = (p - points[j - 1]).normalized()
                let side = Vec2(x: -v.y, y: v.x)
                let sign = random.next().isMultiple(of: 2) ? 1.0 : -1.0
                let lamp = p + side * (sign * (road.width / 2 + 9))
                if clear(lamp, near: 14), coast.dry(lamp, radius: 18), random.next() % 5 < 2,
                   lights.allSatisfy({ $0.point.distance(to: lamp) > 76 }) {
                    lights.append(Light(point: lamp, reflection: nil, color: random.next() % 7 == 0 ? accent : 0xffc36d))
                    let end = lamp + v * 85
                    if random.next() % 5 == 0, clear(end, near: 21), coast.dry(end, radius: 21),
                       (1...4).allSatisfy({ coast.dry(lamp.lerp(end, Double($0)/5), radius: 17) }) {
                        wires.append((lamp, end))
                    }
                }
                for s in [sign, -sign] {
                    if random.next() % 5 == 0 { continue }
                    let tree = !city.warm && random.next() % 10 < (n == 1 || n == 27 ? 7 : n == 29 ? 1 : 4)
                    let w = tree ? rnd(48, 96) : rnd(58, 88)
                    let lot = p + side * (s * (road.width / 2 + w * 0.52 + rnd(5, 21))) + v * rnd(-9, 9)
                    guard canvas.contains(lot), clear(lot, near: w * 0.49), coast.dry(lot, radius: w * 0.71 + 3),
                          buildings.allSatisfy({ $0.center.distance(to: lot) > (w + $0.size) * 0.47 }) else { continue }
                    let rotation = atan2(v.y, v.x).truncatingRemainder(dividingBy: .pi / 2)
                    let turn = rotation > .pi / 4 ? rotation - .pi / 2 : rotation < -.pi / 4 ? rotation + .pi / 2 : rotation
                    buildings.append(Lot(center: lot, size: w, turn: turn + rnd(-0.08, 0.08),
                                         tree: tree, style: Int(random.next() % 4),
                                         festive: random.next() % 5 < (tree ? 2 : 3)))
                }
            }
        }
        lots = buildings.sorted { $0.center.y > $1.center.y }
        lamps = lights
        garlands = wires
        reflections = sparkles
        trips = roadPaths.sorted { $0.count > $1.count }
        footpaths = walks.sorted { $0.count > $1.count }
        boatTrips = canals
    }

    static func otherSites(_ number: Int) -> [Vec2] {
        switch number {
        case 1: return [Vec2(x: 602, y: 1100), Vec2(x: 662, y: 476)]
        case 29: return [Vec2(x: 660, y: 860)]
        default: return []
        }
    }
}

/// Tiny ground actors are rasterized once per design so each trip costs one
/// sprite. A lantern cone and the reflected tail lights travel with the body.
@MainActor
enum TownMiniature {
    enum Kind: Hashable { case taxi, car, bus, tram, skater, walker, ferry, gondola, coach, cat, bell, cabin }
    private static var textures: [Kind: SKTexture] = [:]

    static func make(_ kind: Kind, width: Double) -> SKSpriteNode {
        let texture: SKTexture
        if let cached = textures[kind] { texture = cached }
        else {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 2
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: 112, height: 76), format: format)
            let image = renderer.image { canvas in
                let c = canvas.cgContext
                c.translateBy(x: 56, y: 38)
                func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ hex: Int, _ alpha: Double = 1) {
                    c.setFillColor(UIColor(winter: hex, alpha).cgColor)
                    c.fillEllipse(in: CGRect(x: x - w/2, y: y - h/2, width: w, height: h))
                }
                func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ color: Int) {
                    let rect = CGRect(x: x - w/2, y: y - h/2, width: w, height: h)
                    c.addPath(CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil))
                    c.setFillColor(UIColor(winter: color).cgColor)
                    c.fillPath()
                }
                func bar(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ w: Double, _ color: Int) {
                    c.beginPath()
                    c.move(to: CGPoint(x: x, y: y))
                    c.addLine(to: CGPoint(x: a, y: b))
                    c.setStrokeColor(UIColor(winter: color).cgColor)
                    c.setLineWidth(w)
                    c.setLineCap(.round)
                    c.strokePath()
                }
                let ink = 0x14263d, brass = 0xf4b445, bright = 0xffedb2, snow = 0xe5f0fc
                switch kind {
                case .skater, .walker:
                    let coat = kind == .walker ? 0xd66037 : 0x2b869d
                    oval(-6, 12, 55, 29, ink, 0.30)
                    for side in [-1.0, 1.0] {
                        if kind == .skater { bar(-26, side*14, 17, side*14, 3, snow) }
                        oval(9 * side, 13 * side, 21, 11, ink)
                        bar(-3, 0, -12 * side, 21 * side, 10, coat)
                        oval(-12 * side, 22 * side, 9, 9, 0xffd494)
                    }
                    oval(-4, 0, 35, 31, coat)
                    bar(-3, 2, -25, 8, 6, brass)
                    oval(6, -2, 24, 25, snow)
                    oval(5, -3, 20, 21, coat)
                    oval(0, -7, 9, 9, snow)
                case .cat:
                    oval(0, 12, 62, 22, ink, 0.31)
                    bar(-16, 5, -37, -10, 7, ink)
                    bar(-37, -10, -33, -23, 6, ink)
                    oval(-4, 3, 46, 24, ink)
                    oval(16, -3, 27, 26, ink)
                    for s in [-1.0, 1.0] {
                        bar(12, s*7, 9, s*16, 6, ink)
                        oval(22, s*5, 4, 4, brass)
                    }
                    bar(-15, 7, -19, 20, 7, ink)
                    bar(11, 7, 19, 20, 7, ink)
                case .bell:
                    oval(0, -21, 14, 15, brass)
                    oval(0, 22, 16, 15, 0xce7126)
                    oval(0, -2, 40, 46, brass)
                    box(0, 10, 43, 17, 5, brass)
                    box(0, 16, 56, 9, 4, bright)
                    oval(-9, -6, 7, 20, bright)
                case .ferry, .gondola:
                    for s in [-1.0, 1.0] {
                        bar(-51, 21*s, -20, 8*s, 2, 0x84b9c3)
                        bar(-41, 24*s, -12, 9*s, 1, 0x7ba8b6)
                    }
                    oval(3, 5, 82, 24, ink, 0.38)
                    oval(3, 0, 82, 24, kind == .ferry ? snow : ink)
                    oval(1, 0, 65, 17, 0x753c2b)
                    if kind == .gondola {
                        box(-8, 0, 20, 16, 4, 0xbd4f3c)
                        bar(-24, -25, -14, 18, 3, 0xd2a545)
                        oval(-19, -1, 9, 9, snow)
                    } else {
                        box(0, -3, 47, 20, 6, 0x37637a)
                        box(0, -6, 41, 10, 4, 0xe5e8ce)
                        for i in -2...2 { box(Double(i)*8, 5, 5, 5, 1, bright) }
                        oval(-8, -7, 9, 9, 0xb8432e)
                    }
                    oval(32, 0, 6, 6, bright)
                default:
                    let long = kind == .tram || kind == .bus || kind == .coach
                    let w = long ? 74.0 : 51.0
                    let color: Int
                    switch kind {
                    case .taxi, .tram: color = 0xf3ad29
                    case .coach: color = 0x31667a
                    case .car: color = 0x298385
                    default: color = 0xb83238
                    }
                    oval(0, 8, w+6, 29, ink, 0.40)
                    for x in [-w*0.32, w*0.32] {
                        for s in [-1.0, 1.0] { box(x, 13*s, 11, 6, 2, ink) }
                    }
                    box(0, 0, w, 29, 7, color)
                    box(-2, -2, w - 14, 24, 5, 0x1d374d)
                    box(-4, -4, w - 28, 17, 4, long ? snow : color)
                    let windows = long ? 6 : 3
                    for j in 0..<windows { box((Double(j) - Double(windows-1)/2)*9, 9, 6, 6, 1, bright) }
                    if kind == .taxi { box(-4, -4, 8, 13, 2, bright) }
                    for s in [-1.0, 1.0] {
                        let x = w/2 - 2
                        oval(x, 8*s, 6, 6, bright)
                        oval(-x, 8*s, 4, 5, 0xff6843)
                        c.setFillColor(UIColor(winter: 0xffda8b, 0.30).cgColor)
                        c.move(to: CGPoint(x: x, y: s*8))
                        c.addLine(to: CGPoint(x: 54, y: s*19))
                        c.addLine(to: CGPoint(x: 54, y: s*1))
                        c.closePath()
                        c.fillPath()
                    }
                }
            }
            texture = SKTexture(image: image)
            textures[kind] = texture
        }
        let actor = SKSpriteNode(texture: texture)
        actor.size = CGSize(width: width, height: width * 76 / 112)
        return actor
    }
}

/// The miniature artwork points along local +X (headlights and bows on the
/// right). Sample position and heading in the same Y-up space as the streets.
struct TownTrack: Sendable {
    private struct Knot: Sendable {
        let point: Vec2
        let distance: Double
        var tangent: Vec2
    }

    private let knots: [Knot]
    var length: Double { knots[knots.count - 1].distance }

    init?(_ route: [Vec2]) {
        guard let first = route.first else { return nil }
        var points = [Knot(point: first, distance: 0, tangent: .zero)]
        points.reserveCapacity(route.count)
        for point in route.dropFirst() {
            let i = points.count - 1
            let step = point - points[i].point
            let span = step.length
            guard span > 0.0001 else { continue }
            let direction = step / span
            let joint = points[i].tangent + direction
            points[i].tangent = joint.lengthSquared > 0.0001 ? joint.normalized() : direction
            points.append(Knot(point: point, distance: points[i].distance + span, tangent: direction))
        }
        guard points.count > 1 else { return nil }
        knots = points
    }

    /// A finale uses a single quadratic Bézier. Its end derivatives reproduce
    /// the exact curve with the same Hermite sampler used for multi-stop lanes.
    init?(from origin: Vec2, delta: Vec2, bend: Double) {
        let span = delta.length
        guard span > 0.0001 else { return nil }
        let axis = delta / span
        let turn = Vec2(x: -axis.y, y: axis.x) * (2 * bend / span)
        knots = [Knot(point: origin, distance: 0, tangent: axis + turn),
                 Knot(point: origin + delta, distance: span, tangent: axis - turn)]
    }

    func pose(at progress: Double) -> (point: Vec2, heading: Double) {
        let distance = min(1, max(0, progress)) * length
        var low = 0, high = knots.count - 1
        while high - low > 1 {
            let mid = (low + high) / 2
            if knots[mid].distance <= distance { low = mid } else { high = mid }
        }
        let a = knots[low], b = knots[high]
        let span = b.distance - a.distance
        let t = (distance - a.distance) / span
        // Shared tangents keep the bow turning smoothly through every sample
        // of a canal. Evaluating the derivative also works at rest and on loop.
        let chord = b.point - a.point
        let entry = a.tangent * span, exit = b.tangent * span
        let quadratic = chord * 3 - entry * 2 - exit
        let cubic = entry + exit - chord * 2
        let point = a.point + ((cubic * t + quadratic) * t + entry) * t
        let velocity = (cubic * (3 * t) + quadratic * 2) * t + entry
        return (point, atan2(velocity.y, velocity.x))
    }

    @MainActor
    func action(on node: SKNode, duration: TimeInterval) -> SKAction {
        let start = pose(at: 0)
        node.position = start.point.cg
        node.zRotation = start.heading
        return .customAction(withDuration: duration) { target, elapsed in
            let sample = pose(at: Double(elapsed) / duration)
            target.position = sample.point.cg
            target.zRotation = sample.heading
        }
    }
}

@MainActor
enum LivingTown {
    @discardableResult
    static func install(city: City, on map: SKNode, reduced: Bool) -> SKNode {
        let plan = TownLayout.plan(city)
        let root = SKNode()
        root.name = "town-life"
        root.zPosition = -16
        map.addChild(root)
        guard !reduced else { return root }
        var rng = SplitMix64(seed: city.seed &+ 203)
        func rnd(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &rng) }
        let screen = AABB(x: -28, y: -97, width: 1056, height: 1694)
        func shimmer(at p: Vec2, size: CGSize, color: Int, amount: Double, period: Double) {
            let light = root.halo(radius: 1, color: color, at: p, z: 1)
            light.size = size
            light.alpha = amount * 0.20
            let up = SKAction.fadeAlpha(to: amount, duration: period * 0.36)
            let down = SKAction.fadeAlpha(to: amount * 0.17, duration: period * 0.64)
            up.timingMode = .easeInEaseOut
            down.timingMode = .easeInEaseOut
            light.run(.sequence([.wait(forDuration: rnd(0, 1.5)), .repeatForever(.sequence([up, down]))]))
        }
        let glints = plan.reflections.shuffled(using: &rng).prefix(22)
        for p in glints {
            shimmer(at: p, size: CGSize(width: rnd(20, 51), height: rnd(3, 7)), color: 0x8bd5ef,
                    amount: rnd(0.25, 0.64), period: rnd(1.2, 3.5))
        }
        for lamp in plan.lamps.filter({ screen.contains($0.point) }).shuffled(using: &rng).prefix(15) {
            shimmer(at: lamp.point + Vec2(x: 0, y: 13), size: CGSize(width: 51, height: 50),
                    color: lamp.color, amount: 0.29, period: rnd(1.9, 4.5))
            if let p = lamp.reflection {
                shimmer(at: p, size: CGSize(width: 28, height: 69), color: 0xffad45,
                        amount: 0.38, period: rnd(1.5, 3.2))
            }
        }
        let warmHouses = plan.lots.filter { !$0.tree && $0.festive && screen.contains($0.center) }
        for lot in warmHouses.shuffled(using: &rng).prefix(city.warm ? 3 : 7) {
            let smoke = SKEmitterNode()
            smoke.particleTexture = SpritePaint.halo
            smoke.particleColor = UIColor(winter: city.warm ? 0xffe6bd : 0xd5eeff)
            smoke.particleColorBlendFactor = 1
            smoke.particleBirthRate = 3.7
            smoke.particleLifetime = rnd(1.9, 2.9)
            smoke.particleLifetimeRange = 0.45
            smoke.particleSize = CGSize(width: 17, height: 17)
            smoke.particleScale = 0.74
            smoke.particleScaleSpeed = 0.82
            smoke.particleAlpha = 0.38
            smoke.particleAlphaSpeed = -0.16
            smoke.emissionAngle = 1.45
            smoke.emissionAngleRange = 0.32
            smoke.particleSpeed = 22
            smoke.particleSpeedRange = 6
            smoke.xAcceleration = 9
            smoke.yAcceleration = -3
            smoke.position = lot.chimney.cg
            smoke.zPosition = 9
            smoke.advanceSimulationTime(2.5)
            root.addChild(smoke)
        }

        func travel(_ kind: TownMiniature.Kind, width: Double, along route: [Vec2], speed: Double, alpha: Double) {
            guard let track = TownTrack(route) else { return }
            let actor = TownMiniature.make(kind, width: width)
            actor.alpha = 0
            actor.zPosition = 5
            root.addChild(actor)
            let duration = max(2.1, track.length / speed)
            let trip = track.action(on: actor, duration: duration)
            let fade = SKAction.sequence([.fadeAlpha(to: alpha, duration: 0.52),
                                         .wait(forDuration: duration - 1.04), .fadeOut(withDuration: 0.52)])
            actor.run(.sequence([.wait(forDuration: rnd(0, 1.3)),
                                 .repeatForever(.sequence([.group([trip, fade]), .wait(forDuration: rnd(0.7, 2.1))]))]))
            if kind == .walker || kind == .skater {
                actor.run(.repeatForever(.sequence([.scaleY(to: 0.86, duration: 0.34),
                                                    .scaleY(to: 1.04, duration: 0.34)])))
            }
        }

        let n = city.number
        var occupied = [Vec2]()
        for (routeIndex, route) in (plan.trips + plan.footpaths).enumerated() {
            let pivot = route[route.count / 2]
            guard occupied.allSatisfy({ $0.distance(to: pivot) > 191 }) else { continue }
            let index = occupied.count
            occupied.append(pivot)
            if index < 3 && n != 19 && routeIndex < plan.trips.count {
                let kind: TownMiniature.Kind
                switch n {
                case 7: kind = index == 0 ? .bus : .car
                case 14, 15, 22: kind = index == 0 ? .tram : .car
                case 29: kind = index == 1 ? .car : .taxi
                case 2, 5, 6, 13, 28: kind = index == 0 ? .cabin : .car
                default: kind = .car
                }
                let wide = kind == .bus || kind == .tram
                travel(kind, width: wide ? 58 : 46, along: route, speed: rnd(37, 53), alpha: 0.88)
            } else {
                let walk = Array(route.prefix(9))
                travel(.walker, width: 29, along: walk, speed: 14, alpha: 0.91)
                if index.isMultiple(of: 2) {
                    let pair = walk.map { $0 + Vec2(x: 8, y: 9) }
                    travel(.walker, width: 24, along: pair, speed: 14, alpha: 0.88)
                }
            }
            if occupied.count >= 8 { break }
        }
        for (i, route) in plan.boatTrips.prefix(2).enumerated() {
            let kind: TownMiniature.Kind = n == 1 ? .skater : n == 19 ? .gondola : .ferry
            travel(kind, width: n == 1 ? 31 : (n == 11 && i == 0 ? 30 : 46), along: i == 0 ? route : Array(route.reversed()),
                   speed: n == 1 ? 36 : 27, alpha: 0.84)
        }
        return root
    }
}
