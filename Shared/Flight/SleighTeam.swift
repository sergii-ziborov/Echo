import SpriteKit

@MainActor
extension SKNode {
    /// An upright watch dial marks each dangerous end of a silver team.
    /// The gold bezel distinguishes Santa's dial even when both turn amber.
    @discardableResult
    func echoClock(radius: CGFloat, santa: Bool = false) -> SKShapeNode {
        let face = SKShapeNode(circleOfRadius: radius)
        face.fillColor = SKColor(red: 0.855, green: 1, blue: 1, alpha: 0.96)
        face.strokeColor = SKColor(red: 0.09, green: 0.28, blue: 0.39, alpha: 1)
        face.lineWidth = radius * 0.22
        face.zPosition = 4
        if santa {
            let bezel = SKShapeNode(circleOfRadius: radius * 1.16)
            bezel.strokeColor = SKColor(red: 1, green: 0.81, blue: 0.44, alpha: 1)
            bezel.lineWidth = radius * 0.15
            bezel.zPosition = -0.1
            face.addChild(bezel)
        }
        let hands = CGMutablePath()
        hands.move(to: CGPoint(x: 0, y: radius * 0.60))
        hands.addLine(to: .zero)
        hands.addLine(to: CGPoint(x: radius * 0.48, y: -radius * 0.16))
        let glyph = SKShapeNode(path: hands)
        glyph.strokeColor = face.strokeColor
        glyph.lineWidth = radius * 0.20
        glyph.lineCap = .round
        glyph.lineJoin = .round
        glyph.zPosition = 1
        face.addChild(glyph)
        addChild(face)
        return face
    }
}

/// Frames are packed from a fixed camera, with phase zero at the top of
/// each sheet. SpriteKit's texture rectangles start at the lower left.
@MainActor
enum FlightFrames {
    static let deer = frames("flightDeer", rows: 12)
    static let lead = frames("flightLeader", rows: 12)
    static let driver = frames("flightDriver", rows: 10)
    static let chassis = frames("flightChassis", rows: 1)
    static let load = frames("flightCargo", rows: 1)

    private static func frames(_ name: String, rows: Int) -> [[SKTexture]] {
        let atlas = SKTexture(imageNamed: name)
        return (0..<19).map { x in
            (0..<rows).map { y in
                let cell = CGRect(x: Double(x)/19, y: Double(rows-y-1)/Double(rows),
                                  width: 1.0/19, height: 1.0/Double(rows))
                return SKTexture(rect: cell, in: atlas)
            }
        }
    }

    static func frame(_ phase: Double, count: Int) -> Int {
        let cycles = phase / (2 * .pi)
        return Int((cycles - floor(cycles)) * Double(count)) % count
    }
}

@MainActor
final class SleighCargo {
    let sack = SKSpriteNode(texture: FlightFrames.load[9][0])
    private var delivered: Int?
    private var column = -1

    init(on sleigh: SKSpriteNode) {
        sack.size = sleigh.size
        sleigh.addChild(sack)
        orient(FlightViewAngle(0))
    }

    func orient(_ view: FlightViewAngle) {
        guard column != view.column else { return }
        column = view.column
        sack.texture = FlightFrames.load[column][0]
        let seat = view.project(-1.023, 0.018, 0.91 - 1.42, scale: 1 / 4.65)
        sack.anchorPoint = CGPoint(x: 0.5 + seat.x, y: 0.5 + seat.y)
        sack.position = CGPoint(x: seat.x * sack.size.width, y: seat.y * sack.size.height)
        sack.zPosition = column < 12 ? 0.2 : 0.6
    }

    func mouth(in parent: SKNode) -> CGPoint {
        let height = sack.size.height * (2.13 - 0.91) / 4.65 * FlightViewAngle.height
        return sack.convert(CGPoint(x: 0, y: height), to: parent)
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

/// All pivots stay in map space. A turn changes each animal's view, never
/// the handedness of the entire harness or the order of the two traces.
@MainActor
final class SleighTeam {
    let root = SKNode()
    let shell = SKNode()
    let cargo: SleighCargo?
    let hull: SKSpriteNode
    let driver: SKSpriteNode
    let deer: [SKSpriteNode]
    let traces = SKShapeNode()
    private let gold: SKShapeNode?
    private let ghost: Bool
    // Reuse the original sheets and their shading. A simple colour
    // multiplication would leave the red coats brown instead of silver.
    private static let frost = SKShader(source: """
        void main() {
            vec4 pixel = SKDefaultShading();
            float light = dot(pixel.rgb, vec3(0.36, 0.52, 0.12));
            vec3 ice = pixel.a * vec3(0.05, 0.26, 0.50) + light * vec3(1.08, 1.20, 0.92);
            gl_FragColor = vec4(min(ice, vec3(pixel.a)), pixel.a);
        }
        """)
    #if os(iOS)
    private var glints = [SKSpriteNode]()
    private var nose: SKSpriteNode?
    #endif

    init(ghost: Bool = false) {
        self.ghost = ghost
        gold = ghost ? nil : SKShapeNode()
        let width = 134.0
        let size = CGSize(width: width, height: width)
        hull = SKSpriteNode(texture: FlightFrames.chassis[9][0], size: size)
        driver = SKSpriteNode(texture: FlightFrames.driver[9][0], size: size)
        // Pivot the rider at the hips. The runners of the sleigh remain fixed.
        driver.anchorPoint = CGPoint(x: 0.5, y: 0.43)
        driver.position.y = -0.07 * width
        driver.zPosition = 0.4
        hull.addChild(driver)
        cargo = ghost ? nil : SleighCargo(on: hull)
        deer = (0...FlightHarness.leader).map { i in
            let w = FlightHarness.width(i)
            let sprite = SKSpriteNode(texture: FlightFrames.deer[9][0], size: CGSize(width: w, height: w))
            sprite.zPosition = 1
            return sprite
        }
        if ghost {
            root.setScale(FlightHarness.echoScale)
            for sprite in deer + [driver, hull] { sprite.shader = Self.frost }
            for animal in deer.dropLast() { animal.alpha = 0.72 }
            shell.alpha = 0.83
            traces.alpha = 0.70
        }
        traces.strokeColor = ghost ? SKColor(red: 0.75, green: 0.96, blue: 1, alpha: 1)
            : SKColor(red: 0.34, green: 0.11, blue: 0.04, alpha: 1)
        traces.lineWidth = ghost ? 2.8 : 3.5
        traces.zPosition = -1
        traces.lineCap = .round
        traces.lineJoin = .round
        root.addChild(traces)
        if let gold {
            gold.strokeColor = SKColor(red: 1, green: 0.83, blue: 0.41, alpha: 1)
            gold.lineWidth = 1.55
            gold.lineCap = .round
            gold.lineJoin = .round
            gold.zPosition = -0.9
            root.addChild(gold)
        }
        for animal in deer { root.addChild(animal) }
        #if os(iOS)
        if !ghost {
            let light = SnowLight.point(0xff461c, size: 42)
            light.zPosition = 0.2
            deer[FlightHarness.leader].addChild(light)
            nose = light
            for animal in deer {
                let spark = SnowLight.point(0xffe8a4, size: 15, flare: true)
                spark.zPosition = -0.25
                animal.addChild(spark)
                glints.append(spark)
            }
        }
        #endif
        shell.zPosition = 2
        shell.addChild(hull)
        root.addChild(shell)
    }

    func pose(_ rig: FlightHarness, idle: Double = 0, reduced: Bool, bump: Double = 0) {
        let phase = reduced ? 0 : rig.phase + idle
        let bank = reduced ? 0 : rig.bank
        let pace = reduced ? 0 : rig.speed
        let seat = rig.seat
        shell.position = CGPoint(x: seat.x, y: seat.y)
        let view = FlightViewAngle(rig.hullCourse)
        let beat = phase * 0.52
        let frame = FlightFrames.frame(beat, count: 10)
        hull.texture = FlightFrames.chassis[view.column][0]
        driver.texture = FlightFrames.driver[view.column][frame]
        hull.xScale = view.mirror
        hull.zRotation = view.residual + bank * 0.14 + (reduced ? 0 :
            (0.021 * sin(beat - 0.55) * pace + bump * 0.19) * view.mirror)
        hull.position.y = reduced ? 0 : (1.7 + 2.25 * pace) * cos(beat - 0.65) + bump * 13
        let shift = reduced ? 0 : (rig.lean * cos(rig.hullCourse) - bank * sin(rig.hullCourse))
        driver.zRotation = -0.15 * shift * view.mirror
        driver.position.x = 0.013 * hull.size.width * shift * view.mirror
        cargo?.orient(view)
        cargo?.sack.zRotation = view.mirror * (-0.105 * bank + 0.035 * sin(beat - 1.05) * pace)

        let runners = rig.runners(phase: phase, reduced: reduced)
        var collars = [CGPoint]()
        collars.reserveCapacity(deer.count)
        for (i, animal) in deer.enumerated() {
            let runner = runners[i]
            let direction = FlightViewAngle(runner.heading)
            let frames = i == FlightHarness.leader ? FlightFrames.lead : FlightFrames.deer
            let step = FlightFrames.frame(runner.stride, count: 12)
            animal.texture = frames[direction.column][step]
            let p = runner.center
            animal.position = CGPoint(x: p.x, y: p.y)
            animal.xScale = direction.mirror
            animal.zRotation = direction.residual + runner.roll
            let collar = direction.project(-0.20, 0, 0.91 - 1.1, scale: animal.size.width / 4.45)
            collars.append(animal.convert(CGPoint(x: collar.x, y: collar.y), to: root))
            #if os(iOS)
            if !ghost {
                // A glint leaves the hind hoof on push-off. Sampling the
                // stride keeps every spark in sync through pauses and rewinds.
                let cycle = runner.stride / (2 * .pi) + 0.26
                let age = (cycle - floor(cycle)) * 3.8
                let spark = glints[i]
                spark.isHidden = age >= 1 || pace < 0.2
                if !spark.isHidden {
                    let foot = direction.project(-1.15 - age * 1.8, -0.25, -1.1 - age * 0.8,
                                                 scale: animal.size.width / 4.45)
                    spark.position = foot.cg
                    spark.alpha = sin(age * .pi) * min(0.86, pace)
                    spark.zRotation = age * 0.85
                }
                if i == FlightHarness.leader {
                    nose?.position = direction.project(1.55 + 0.14 * cos(runner.stride), 0,
                                                       0.46 - 0.14 * sin(runner.stride),
                                                       scale: animal.size.width / 4.45).cg
                    nose?.alpha = reduced ? 0.5 : 0.58 + 0.15 * cos(beat)
                }
            }
            #endif
        }
        let path = CGMutablePath()
        for side in 0..<2 {
            let lateral = (side == 0 ? 1.0 : -1.0) * view.mirror
            let hitch = view.project(1.53, lateral * 0.46, 1.26 - 1.42, scale: hull.size.width / 4.65)
            var start = hull.convert(CGPoint(x: hitch.x, y: hitch.y), to: root)
            path.move(to: start)
            for row in 0..<5 {
                let end = collars[min(collars.count - 1, row * 2 + side)]
                let dx = end.x - start.x, dy = end.y - start.y
                let length = max(1, hypot(dx, dy))
                // A taut outside rein, a little slack on the inside of a
                // turn. Both hang more when the team comes to a hover.
                let sideSign = side == 0 ? 1.0 : -1.0
                let tension = min(1, max(0, pace - sideSign * bank * 0.38))
                let flutter = reduced ? 0 : 1.8 * sin(phase - Double(row) * 0.82 + sideSign)
                let sag = 2 + (1 - tension) * 6.5 + flutter
                let curve = min(4, length * 0.09) * bank
                let control = CGPoint(x: start.x + 0.5 * dx + dy / length * curve,
                                      y: start.y + 0.5 * dy - dx / length * curve - sag)
                path.addQuadCurve(to: end, control: control)
                start = end
            }
        }
        traces.path = path
        gold?.path = path
    }
}
