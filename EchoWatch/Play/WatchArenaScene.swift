import SpriteKit
import WatchKit

@MainActor
final class WatchArenaScene: SKScene {
    private let town: WatchTownArt
    private let nextFrame: @MainActor (Double) -> WristFrame?
    private var lastTime: TimeInterval?
    private let sleigh = SKNode()
    private let team = SleighTeam()
    private let houseCount: Int
    private let launch: WristMotion
    private var motion: WristMotion
    private var idle = 0.0
    private var trails: [WristTrail] = []
    private let halo = SKShapeNode(circleOfRadius: 70)
    private let echoDelay: Int
    private var echoes = [(node: SKNode, team: SleighTeam, motion: WristMotion)]()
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
        let departure = (city.houses.first?.position ?? city.arrival) - city.arrival
        launch = WristMotion(start: city.arrival, heading: atan2(departure.y, departure.x))
        motion = launch
        echoDelay = city.echoTicks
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
        team.root.setScale(WristMotion.teamScale)
        sleigh.addChild(team.root)
        halo.strokeColor = SKColor(red: 1, green: 0.8, blue: 0.35, alpha: 1)
        halo.lineWidth = 8
        halo.glowWidth = 14
        halo.zPosition = 3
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
            let echo = SKNode()
            let ghost = SleighTeam(ghost: true)
            ghost.root.setScale(1.45)
            echo.addChild(ghost.root)
            echo.zPosition = 9
            echo.isHidden = true
            let ring = SKShapeNode(circleOfRadius: 61)
            ring.strokeColor = .white
            ring.lineWidth = 7
            ring.zPosition = 3
            echo.addChild(ring)
            trails.append(WristTrail(map: town.root, silver: true))
            echoes.append((echo, ghost, launch))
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
        // A pause/resume also changes the remote revision, but it does not
        // start a new path. Repeated packets must not drive the gait twice.
        let newRun = previous?.run != frame.run
        let gap = frame.tick - (previous?.tick ?? 0)
        let reset = newRun || previous?.rewinds != frame.rewinds || gap < 0 || gap > WristMotion.maxGap
        let waiting = frame.phase == .ready && !reduced
        guard reset || gap > 0 || waiting || previous?.phase != frame.phase else { return }
        if newRun {
            idle = 0
            motion = launch
            for i in echoes.indices { echoes[i].motion = launch }
        }
        if reset {
            sleigh.removeAction(forKey: "crash")
            sleigh.zRotation = 0
        }
        sleigh.isPaused = frame.phase == .paused
        if waiting { idle += min(dt, 0.06) * 2.2 }
        if previous?.delivered != frame.delivered { town.illuminate(frame) }
        if !reduced {
            trails[0].update(frame.player, tick: frame.tick, reset: reset)
        }
        motion.follow(frame.player, at: frame.tick)
        sleigh.position = WatchTownArt.point(frame.player)
        team.pose(motion.rig, idle: idle, reduced: reduced)
        team.cargo?.update(delivered: frame.delivered.nonzeroBitCount, total: houseCount,
                           animated: !reset && !reduced)
        halo.isHidden = !frame.boosted && !frame.shielded
        star.isHidden = frame.star == nil
        if let position = frame.star { star.position = WatchTownArt.point(position) }
        for id in echoes.indices {
            let echo = echoes[id].node
            echo.isHidden = !frame.echoes.indices.contains(id)
            if !reduced {
                trails[id + 1].update(echo.isHidden ? nil : frame.echoes[id], tick: frame.tick, reset: reset)
            }
            if echo.isHidden {
                if reset { echoes[id].motion = launch }
                continue
            }
            echo.alpha = frame.dangerous & (1 << id) != 0 ? 1 : 0.44
            echo.position = WatchTownArt.point(frame.echoes[id])
            let age = max(0, frame.tick - (id + 1) * echoDelay)
            echoes[id].motion.follow(frame.echoes[id], at: age)
            echoes[id].team.pose(echoes[id].motion.rig, idle: idle, reduced: reduced)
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
        if !reduced, !newRun, previous?.phase == .flying, frame.phase == .crashed {
            sleigh.run(.sequence([.rotate(byAngle: 0.35, duration: 0.09), .rotate(toAngle: 0, duration: 0.24)]),
                       withKey: "crash")
        }
        previous = frame
    }

}

/// The watch receives positions at 20 or 30 Hz, while the harness runs at
/// 60 Hz. Keep enough pose history for the world's three-second rewind and
/// its fallback search, without retaining the entire flight on the watch.
private struct WristMotion {
    static let teamScale = 1.53
    static let maxGap = 36  // 0.6 s, the remote disconnect interval
    private var history = [(tick: Int, rig: FlightHarness)?](repeating: nil, count: 362)
    private var tick = 0
    private var position: Vec2
    private let heading: Double
    private(set) var rig: FlightHarness

    init(start: Vec2, heading: Double) {
        self.heading = heading
        position = start
        rig = FlightHarness(departure: heading)
    }

    mutating func follow(_ point: Vec2, at next: Int) {
        guard next != tick else { return }
        let gap = next - tick
        if gap < 0, let saved = history[next % history.count], saved.tick == next {
            rig = saved.rig
        } else if gap < 0 || gap > Self.maxGap {
            // Joining mid-flight has no earlier packets to replay. Do not
            // synthesize a long flight or turn toward a discarded future.
            let delta = point - position
            let angle = gap > 0 && delta.length > 0.3 ? atan2(delta.y, delta.x) : heading
            self = WristMotion(start: point, heading: heading)
            rig = FlightHarness(departure: angle)
        } else {
            let step = (point - position) / Double(gap)
            for t in (tick + 1)...next {
                rig.advance(by: step, near: position + step * Double(t - tick), scale: Self.teamScale)
                history[t % history.count] = (t, rig)
            }
        }
        tick = next
        position = point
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
