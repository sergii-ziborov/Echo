import SpriteKit

/// The two renders share a camera. Pin the bottom of the sack to the seat so
/// it can settle independently of the runners, including during a tumble.
@MainActor
final class SleighCargo {
    let sack = SKSpriteNode(imageNamed: "giftSack")
    private var delivered: Int?

    init(on sleigh: SKSpriteNode) {
        sack.size = sleigh.size
        sack.anchorPoint = CGPoint(x: 0.22, y: 0.33)
        sack.position = CGPoint(x: -0.28 * sleigh.size.width, y: -0.17 * sleigh.size.height)
        sack.zPosition = -0.2
        sleigh.addChild(sack)
    }

    func mouth(in parent: SKNode) -> CGPoint {
        sack.convert(CGPoint(x: 0, y: sack.size.height * 0.39), to: parent)
    }

    func update(delivered count: Int, total: Int, animated: Bool) {
        guard delivered != count, total > 0 else { return }
        let unloading = delivered.map { count > $0 } ?? false
        delivered = count
        let left = 1 - min(1, max(0, CGFloat(count) / CGFloat(total)))
        let width = 0.55 + 0.45 * left
        let height = left == 0 ? 0.01 : 0.24 + 0.76 * left
        sack.removeAction(forKey: "settle")
        sack.isHidden = false
        if animated && unloading {
            let drop = SKAction.scaleX(to: width * 1.035, y: height * 0.86, duration: 0.11)
            let settle = SKAction.scaleX(to: width, y: height, duration: 0.16)
            settle.timingMode = .easeOut
            var actions = [drop, settle]
            if left == 0 { actions.append(.hide()) }
            sack.run(.sequence(actions), withKey: "settle")
        } else {
            sack.xScale = width
            sack.yScale = height
            sack.isHidden = left == 0
        }
    }
}

/// Four pairs and a single leader. All offsets are cosmetic, in the sleigh's
/// local +X direction. The reins connect successive collars on the same side.
struct ReindeerFormation {
    static let leader = 8
    static let indices = 0...leader

    static func width(_ i: Int) -> CGFloat { i == leader ? 48 : 41 }

    static func position(_ i: Int, phase: Double, motion: Double, bend: Double) -> CGPoint {
        let row = Double(i / 2)
        let side = i == leader ? 0.0 : (i.isMultiple(of: 2) ? 1.0 : -1.0)
        let step = phase - row * 0.84 + side * 0.98
        let lift = sin(step) * (0.75 + motion * 2.2)
        return CGPoint(x: 74 + row * 40 + side * 3 + motion * 1.5 * cos(step),
                       y: side * (21 - row * 0.7) + lift + bend * (1.9 * row * row - 6))
    }

    static func frame(_ i: Int, phase: Double) -> Int {
        let offset = i == leader ? 0 : (i.isMultiple(of: 2) ? 0.98 : -0.98)
        let stride = phase - Double(i / 2) * 0.84 + offset
        return Int(floor(stride * 4 / .pi)) & 7
    }

    static func sprite(_ i: Int, frame: Int) -> String {
        if i == leader { return "leadDeer\(frame)" }
        return frame == 0 ? "harnessDeer" : "harnessDeer\(frame)"
    }
}

@MainActor
final class SleighTeam {
    let root = SKNode()
    private let deer: [SKSpriteNode]
    private let reins: [SKSpriteNode]
    private static let pairs = (0..<8).map { SKTexture(imageNamed: ReindeerFormation.sprite(0, frame: $0)) }
    private static let leader = (0..<8).map { SKTexture(imageNamed: ReindeerFormation.sprite(8, frame: $0)) }

    init(ghost: Bool = false) {
        let count = ghost ? 1 : ReindeerFormation.indices.count
        deer = (0..<count).map { i in
            let animal = SKSpriteNode(imageNamed: ghost ? "frostDeer" : ReindeerFormation.sprite(i, frame: 0))
            let width = ghost ? 51 : ReindeerFormation.width(i)
            animal.size = CGSize(width: width, height: width)
            animal.zPosition = 1
            return animal
        }
        let leather = SKColor(red: 0.36, green: 0.11, blue: 0.06, alpha: 1)
        let gold = SKColor(red: 1, green: 0.86, blue: 0.44, alpha: 1)
        let ice = SKColor(red: 0.65, green: 0.9, blue: 1, alpha: 1)
        reins = (0..<(ghost ? 1 : count + 1)).map { _ in
            let rein = SKSpriteNode(color: ghost ? ice : leather, size: CGSize(width: 1, height: 3.4))
            let thread = SKSpriteNode(color: ghost ? .white : gold, size: CGSize(width: 1, height: 1.65))
            thread.position.y = 0.65
            rein.addChild(thread)
            return rein
        }
        for node in reins + deer { root.addChild(node) }
    }

    func pose(phase: Double, motion: Double, pitch: Double, bend: Double, reduced: Bool) {
        for (i, animal) in deer.enumerated() {
            if deer.count == 1 {
                animal.position = CGPoint(x: 70, y: reduced ? 0 : sin(phase) * 3)
            } else {
                animal.position = ReindeerFormation.position(i, phase: phase, motion: motion, bend: bend)
                let frames = i == ReindeerFormation.leader ? Self.leader : Self.pairs
                let stride = ReindeerFormation.frame(i, phase: reduced ? 0 : phase)
                if animal.texture !== frames[stride] { animal.texture = frames[stride] }
            }
            let gait = phase - Double(i / 2) * 0.84 + (i.isMultiple(of: 2) ? 0.98 : -0.98)
            animal.zRotation = pitch * 0.58 + (reduced ? 0 : 0.10 * sin(gait - 0.6) + bend * 0.22)
        }
        for (i, rein) in reins.enumerated() {
            let side = i.isMultiple(of: 2) ? 1.0 : -1.0
            // Both reins leave the bow even on steep climbs, when Santa stays upright.
            let yoke = -12 + side * 4
            let start = i < 2 ? CGPoint(x: 36 * cos(pitch) - yoke * sin(pitch),
                                        y: 36 * sin(pitch) + yoke * cos(pitch)) : deer[i-2].position
            let end = deer[min(i, deer.count-1)].position
            let x = end.x - start.x, y = end.y - start.y
            rein.position = CGPoint(x: start.x + x / 2, y: start.y + y / 2)
            rein.zRotation = atan2(y, x)
            rein.xScale = hypot(x, y)
        }
    }
}
