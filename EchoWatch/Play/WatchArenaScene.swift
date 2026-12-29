import SpriteKit
import WatchKit

@MainActor
final class WatchArenaScene: SKScene {
    private let town: WatchTownArt
    private let nextFrame: @MainActor (Double) -> WristFrame?
    private var lastTime: TimeInterval?
    private let sleigh = WatchTownArt.sprite("sleighEmpty", width: 224)
    private lazy var cargo = SleighCargo(on: sleigh)
    private let team = SleighTeam()
    private let houseCount: Int
    private let departure: Vec2
    private var trails: [WristTrail] = []
    private let halo = SKShapeNode(circleOfRadius: 70)
    private var echoes = [SKSpriteNode]()
    private var planes = [(plane: SKSpriteNode, heli: SKSpriteNode, jet: SKSpriteNode, seaplane: SKSpriteNode, warning: SKLabelNode)]()
    private let star = SKLabelNode(text: "★")
    private let reduced = WKAccessibilityIsReduceMotionEnabled()
    private var previous: WristFrame?
    private let cityNumber: Int
    private let aircraftCount: Int
    private let echoCount: Int

    init(city: City, size: CGSize, nextFrame: @escaping @MainActor (Double) -> WristFrame?) {
        self.nextFrame = nextFrame
        town = WatchTownArt(city: city)
        cityNumber = city.number
        houseCount = city.houses.count
        departure = (city.houses.first?.position ?? city.arrival) - city.arrival
        aircraftCount = city.airways.count
        echoCount = city.echoLimit
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = SKColor(red: 0.065, green: 0.13, blue: 0.215, alpha: 1)
        addChild(town.root)
        layoutTown()
        buildActors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    private func layoutTown() {
        let scale = min(size.width / 1035, size.height / 1540)
        town.root.setScale(scale)
        town.root.position = CGPoint(x: size.width / 2 - 500 * scale, y: size.height / 2 - 750 * scale)
    }

    private func buildActors() {
        team.root.setScale(1.45)
        team.root.zPosition = -6.5
        sleigh.addChild(team.root)
        halo.strokeColor = SKColor(red: 1, green: 0.8, blue: 0.35, alpha: 1)
        halo.lineWidth = 8
        halo.glowWidth = 14
        sleigh.addChild(halo)
        trails.append(WristTrail(map: town.root, silver: false))
        sleigh.zPosition = 11
        town.root.addChild(sleigh)
        star.fontColor = .yellow
        star.fontSize = 112
        star.verticalAlignmentMode = .center
        star.zPosition = 6
        town.root.addChild(star)
        for _ in 0..<echoCount {
            let echo = WatchTownArt.sprite("past", width: 208)
            echo.zPosition = 9
            echo.isHidden = true
            let ring = SKShapeNode(circleOfRadius: 61)
            ring.strokeColor = .white
            ring.lineWidth = 7
            echo.addChild(ring)
            trails.append(WristTrail(map: town.root, silver: true))
            echoes.append(echo)
            town.root.addChild(echo)
        }
        for _ in 0..<aircraftCount {
            let plane = WatchTownArt.sprite("plane", width: 155)
            let heli = WatchTownArt.sprite("heli", width: 155)
            let jet = WatchTownArt.sprite("jet", width: 155)
            let float = WatchTownArt.sprite("float", width: 155)
            let warning = SKLabelNode(text: "›")
            warning.fontColor = .orange
            warning.fontSize = 119
            warning.verticalAlignmentMode = .center
            for node: SKNode in [plane, heli, jet, float, warning] {
                node.zPosition = 7
                node.isHidden = true
                town.root.addChild(node)
            }
            planes.append((plane, heli, jet, float, warning))
        }
    }

    // On watchOS the SpriteKit callbacks are unannotated but driven on main.
    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        nonisolated(unsafe) let scene = self
        MainActor.assumeIsolated { scene.layoutTown() }
    }

    override func update(_ currentTime: TimeInterval) {
        nonisolated(unsafe) let scene = self
        MainActor.assumeIsolated { scene.advance(to: currentTime) }
    }

    private func advance(to time: TimeInterval) {
        let dt = lastTime.map { max(0, time - $0) } ?? 0
        lastTime = time
        guard let frame = nextFrame(dt), frame.cityNumber == cityNumber else { return }
        if previous?.delivered != frame.delivered { town.illuminate(frame) }
        let reset = previous?.run != frame.run || previous?.revision != frame.revision ||
            previous?.rewinds != frame.rewinds || (previous?.tick ?? 0) > frame.tick
        if !reduced {
            trails[0].update(frame.player, tick: frame.tick, reset: reset)
        }
        let movement = reset ? departure : frame.player - (previous?.player ?? frame.player)
        if movement.length > 0.3 {
            if abs(movement.x) > 0.1 * movement.length { sleigh.xScale = movement.x < 0 ? -1 : 1 }
            let angle = atan2(movement.y, abs(movement.x))
            team.root.zRotation = angle
            team.root.position = CGPoint(x: 38 * cos(angle), y: 38 * sin(angle))
        }
        sleigh.position = WatchTownArt.point(frame.player)
        team.pose(phase: reduced ? 0 : Double(frame.tick) * 14 / 60,
                  motion: frame.phase == .flying ? 1 : 0, pitch: -team.root.zRotation,
                  bend: 0, reduced: reduced)
        cargo.update(delivered: frame.delivered.nonzeroBitCount, total: houseCount,
                     animated: !reset && !reduced)
        halo.isHidden = !frame.boosted && !frame.shielded
        star.isHidden = frame.star == nil
        if let position = frame.star { star.position = WatchTownArt.point(position) }
        for (id, echo) in echoes.enumerated() {
            echo.isHidden = !frame.echoes.indices.contains(id)
            if !reduced {
                trails[id + 1].update(echo.isHidden ? nil : frame.echoes[id], tick: frame.tick, reset: reset)
            }
            if !echo.isHidden {
                echo.alpha = frame.dangerous & (1 << id) != 0 ? 1 : 0.44
                orient(echo, position: frame.echoes[id])
            }
        }
        for (id, pair) in planes.enumerated() {
            pair.plane.isHidden = true
            pair.heli.isHidden = true
            pair.jet.isHidden = true
            pair.seaplane.isHidden = true
            pair.warning.isHidden = true
            guard frame.planes.indices.contains(id) else { continue }
            let item = frame.planes[id]
            let body = item.helicopter ? pair.heli : item.jet ? pair.jet : item.seaplane ? pair.seaplane : pair.plane
            body.position = WatchTownArt.point(item.position)
            body.xScale = item.facingLeft ? -1 : 1
            body.alpha = item.warning ? 0.6 : 1
            body.isHidden = false
            if item.warning {
                pair.warning.isHidden = false
                pair.warning.xScale = item.facingLeft ? -1 : 1
                pair.warning.position = CGPoint(x: item.facingLeft ? 880 : 120, y: item.position.y)
            }
        }
        if !reduced, previous?.phase == .flying, frame.phase == .crashed {
            sleigh.run(.sequence([.rotate(byAngle: 0.35, duration: 0.09), .rotate(toAngle: 0, duration: 0.24)]))
        }
        previous = frame
    }

    private func orient(_ actor: SKSpriteNode, position: Vec2) {
        let dx = position.x - actor.position.x
        if abs(dx) > 0.3 { actor.xScale = dx < 0 ? -1 : 1 }
        actor.position = WatchTownArt.point(position)
    }
}

/// Short, time-based trails on the watch. Repeated remote frames never
/// spawn another spark. Changing visit or rewinding clears every sample.
@MainActor
private final class WristTrail {
    private var samples: [(tick: Int, point: Vec2)] = []
    private var sparks = [SKShapeNode]()
    private let silver: Bool

    init(map: SKNode, silver: Bool) {
        self.silver = silver
        let tint = silver ? SKColor(red: 0.6, green: 0.9, blue: 1, alpha: 1) :
                            SKColor(red: 1, green: 0.76, blue: 0.24, alpha: 1)
        for i in 0..<(silver ? 6 : 12) {
            let spark = SKShapeNode(circleOfRadius: silver ? 9 : 12)
            spark.fillColor = i % 3 == 0 ? .white : tint
            spark.strokeColor = tint
            spark.lineWidth = 3
            spark.glowWidth = silver ? 5 : 10
            spark.zPosition = silver ? 5 : 6
            spark.isHidden = true
            sparks.append(spark)
            map.addChild(spark)
        }
    }

    func update(_ point: Vec2?, tick: Int, reset: Bool) {
        if reset || point == nil {
            samples.removeAll(keepingCapacity: true)
            for spark in sparks { spark.isHidden = true }
        }
        guard let point else { return }
        if let last = samples.last, tick == last.tick { return }
        if samples.last.map({ tick - $0.tick >= (silver ? 6 : 5) }) ?? true {
            samples.append((tick, point))
            if samples.count > sparks.count { samples.removeFirst() }
        }
        for (i, spark) in sparks.enumerated() {
            guard samples.indices.contains(i) else { spark.isHidden = true; continue }
            let sample = samples[i]
            let life = 1 - Double(tick - sample.tick) / (silver ? 40 : 72)
            spark.isHidden = life < 0.05 || sample.point.distance(to: point) < 64
            if spark.isHidden { continue }
            spark.position = WatchTownArt.point(sample.point)
            spark.alpha = life
            spark.setScale(0.65 + life * 0.62)
        }
    }
}
