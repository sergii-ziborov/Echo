import SpriteKit
import WatchKit

@MainActor
final class WatchArenaScene: SKScene {
    private let town: WatchTownArt
    private let nextFrame: @MainActor (Double) -> WristFrame?
    private var lastTime: TimeInterval?
    private let sleigh = WatchTownArt.sprite("sleigh", width: 262)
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
        halo.strokeColor = SKColor(red: 1, green: 0.8, blue: 0.35, alpha: 1)
        halo.lineWidth = 8
        halo.glowWidth = 14
        sleigh.addChild(halo)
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
        orient(sleigh, position: frame.player)
        halo.isHidden = !frame.boosted && !frame.shielded
        star.isHidden = frame.star == nil
        if let position = frame.star { star.position = WatchTownArt.point(position) }
        for (id, echo) in echoes.enumerated() {
            echo.isHidden = !frame.echoes.indices.contains(id)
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
