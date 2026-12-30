import SpriteKit
import UIKit

@MainActor
extension SKNode {
    @discardableResult
    func art(_ key:String, _ width:CGFloat, at point:Vec2 = .zero, z:CGFloat = 0) -> SKSpriteNode {
        let node = SKSpriteNode(imageNamed:key)
        node.size=CGSize(width:width,height:width)
        node.position=point.cg
        node.zPosition=z
        addChild(node)
        return node
    }

    @discardableResult
    func disc(_ radius:CGFloat, _ color:Int, at point:Vec2 = .zero, z:CGFloat = 0) -> SKShapeNode {
        let node=SKShapeNode(circleOfRadius:radius)
        node.fillColor=UIColor(winter:color)
        node.strokeColor = .clear
        node.position=point.cg
        node.zPosition=z
        addChild(node)
        return node
    }
    @discardableResult
    func ring(_ r:CGFloat, _ color:Int, _ w:CGFloat, z:CGFloat = 0) -> SKShapeNode {
        let node=disc(r,color,z:z)
        node.fillColor = .clear
        node.strokeColor=UIColor(winter:color)
        node.lineWidth=w
        return node
    }
    func halo(radius:CGFloat, color:Int, at point:Vec2 = .zero, z:CGFloat = 0) -> SKSpriteNode {
        let light=SKSpriteNode(texture:SpritePaint.halo, color: UIColor(winter:color),
                               size:CGSize(width:radius*2,height:radius*2))
        light.colorBlendFactor=1
        light.blendMode = .add
        light.position=point.cg
        light.zPosition=z
        addChild(light)
        return light
    }
}

@MainActor
enum SpritePaint {
    static let halo:SKTexture = {
        let format=UIGraphicsImageRendererFormat()
        format.scale=1
        let image=UIGraphicsImageRenderer(size:CGSize(width:192,height:192),format:format).image { ctx in
            let values:[CGFloat]=[1,0.49,0.13,0]
            let g=CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors:values.map{ UIColor.white.withAlphaComponent($0).cgColor } as CFArray,locations:[0,0.24,0.63,1])!
            ctx.cgContext.drawRadialGradient(g,startCenter:CGPoint(x:96,y:96),startRadius:0,
                                             endCenter:CGPoint(x:96,y:96),endRadius:96,options:[])
        }
        return SKTexture(image:image)
    }()
}

@MainActor
final class ChristmasRoof {
    let root=SKNode()
    let lit:SKSpriteNode
    let ribbon:SKSpriteNode
    let warmth:SKSpriteNode
    let snow:SKShapeNode
    let house:House
    var delivered=false
    init(_ city:City,_ h:House) {
        house=h
        root.position=h.position.cg
        let anchor=Vec2(x:0,y:-13)
        let skin=TownPainting.houseArt(city,h.id,false)
        root.art(skin,165,at:anchor)
        lit=root.art(TownPainting.houseArt(city,h.id,true),165,at:anchor,z:1)
        warmth=root.halo(radius:145,color:0xff8922,at:Vec2(x:0,y:-64),z:2)
        warmth.yScale=0.70
        lit.alpha=0
        warmth.alpha=0
        let lip=SKShapeNode(ellipseOf:CGSize(width:43,height:11))
        lip.fillColor=UIColor(winter:0xf1fcff)
        lip.strokeColor = .clear
        lip.zPosition=3
        lip.position=((h.eave-h.position)*0.78).cg
        lip.zRotation=atan2(h.tangent.y,h.tangent.x)
        lip.alpha=city.warm ? 0.24 : 0.9
        root.addChild(lip)
        snow=lip
        let trim=root.disc(24,0xffedbc,z:4)
        trim.strokeColor=UIColor(winter:0x8c3425,0.55)
        trim.fillColor=UIColor(winter:0xffe390,0.36)
        trim.lineWidth=2.4
        trim.name="trim"
        // Keep an upcoming gift readable when the leader flies over its roof.
        ribbon=root.art("parcel",55,z:27)
    }
    func set(_ on:Bool, animated:Bool, arrival:TimeInterval = 0) {
        guard delivered != on else { return }
        delivered=on
        root.childNode(withName:"trim")?.isHidden=on
        ribbon.isHidden=on
        for node in [lit,warmth] {node.removeAllActions()}
        if on && animated {
            lit.run(.sequence([.wait(forDuration:arrival),.fadeIn(withDuration:0.22)]))
            warmth.run(.sequence([.wait(forDuration:arrival + 0.1),.fadeAlpha(to:0.67,duration:0.28)]))
        } else {lit.alpha=on ? 1 : 0; warmth.alpha=on ? 0.67 : 0}
    }
}

@MainActor
final class Sleigh {
    let node = SKNode()
    private let shadow: SKSpriteNode
    private let team: SleighTeam
    var shell: SKNode { team.shell }
    private let light: SKSpriteNode
    private let wake: SleighWake
    var plume: SKNode { wake.root }
    private let future = SKShapeNode()
    private let rim: SKShapeNode
    private let santaClock: SKShapeNode?
    private let ghost: Bool
    private var cueOutline: SKShapeNode?
    private var cueWave: SKShapeNode?
    private var cueGlint: SKSpriteNode?
    private var rig: FlightHarness
    private var seatPath: [Vec2]
    private var lastTick = -1
    private var previousMode = false
    private var idle = 0.0
    private var idleTime: Double?
    private var departureTick = 0

    #if DEBUG
    var teamFocus: CGPoint {
        let seat = team.shell.position
        return CGPoint(x: node.position.x + seat.x * 0.52, y: node.position.y + seat.y * 0.52)
    }
    #endif

    init(_ sky: SKNode, city: City, index: Int, decoration: Int) {
        ghost = index > 0
        let direction = (city.houses.first?.position ?? city.arrival) - city.arrival
        let harness = FlightHarness(departure: atan2(direction.y, direction.x), origin: city.arrival,
                                    scale: ghost ? FlightHarness.echoScale : 1)
        rig = harness
        seatPath = [city.arrival + harness.seatOffset]
        let tint = ghost ? 0xa5edff : 0xffb33d
        node.zPosition = ghost ? 50 : 60
        sky.addChild(node)
        shadow = SKSpriteNode(texture: SpritePaint.halo, color: UIColor(winter: 0x02152a),
                              size: CGSize(width: ghost ? 122 : 168, height: 84))
        shadow.colorBlendFactor = 1
        shadow.alpha = ghost ? 0.48 : 0.74
        shadow.zPosition = -2
        node.addChild(shadow)
        light = node.halo(radius: ghost ? 76 : 103, color: tint, z: -1)
        team = SleighTeam(ghost: ghost)
        node.addChild(team.root)
        if ghost {
            rim = node.echoClock(radius: 16)
            rim.position = CGPoint(x: -23, y: -20)
            santaClock = node.echoClock(radius: 16, santa: true)
        } else {
            rim = node.ring(40, 0xffdf89, 4.5, z: 4)
            santaClock = nil
            // The first deer is at the origin of the whole team. Keep the
            // handle independent of the banking, bobbing and trail.
            let outline = node.ring(40, 0x382312, 8.5, z: 3.8)
            outline.alpha = 0.70
            cueOutline = outline
            let wave = node.ring(40, 0xffde80, 3, z: 3.7)
            wave.glowWidth = 4
            cueWave = wave
            let glint = SnowLight.point(0xfff3ba, size: 21, flare: true)
            glint.position = CGPoint(x: 28, y: 28)
            glint.zPosition = 1
            rim.addChild(glint)
            cueGlint = glint
        }
        wake = SleighWake(ghost: ghost, decoration: decoration)
        sky.addChild(wake.root)
        future.strokeColor = UIColor(winter: 0xffe1af)
        future.lineWidth = 6
        future.lineCap = .round
        future.zPosition = 44
        sky.addChild(future)
        future.isHidden = true
    }

    func giftOrigin(in effects: SKNode) -> Vec2 {
        let point = team.cargo?.mouth(in: effects) ?? node.convert(.zero, to: effects)
        return Vec2(x: point.x, y: point.y)
    }

    func update(at position: Vec2, tick: Int, index: Int, world: FlightWorld, clock: Double, reduced: Bool) {
        let valid = world.path.indices.contains(tick)
        node.isHidden = !valid
        plume.isHidden = !valid
        future.isHidden = true
        guard valid else { lastTick = -1; return }
        node.position = position.cg
        let steps = tick - lastTick
        let first = lastTick < 0
        if first || steps != 0 || previousMode != reduced || (tick == 0 && !reduced) {
            // The warm trail comes from the runners of the sleigh, never
            // from the reindeer at the touch point. Replay skipped samples.
            if tick < rig.tick { seatPath.removeSubrange(1...) }
            rig.follow(world.path, through: tick) { index, seat in
                self.seatPath.append(world.path[index] + seat)
            }
            if !world.hasStarted {
                idle += max(0, min(0.06, clock - (idleTime ?? clock))) * 2.35
                idleTime = clock
            }
            let bump: Double
            if let contact = world.lastTumbleTick, !ghost, (0..<48).contains(tick - contact) {
                bump = sin(.pi * Double(tick - contact) / 48)
            } else { bump = 0 }
            team.pose(rig, idle: idle, reduced: reduced, bump: bump)
            team.cargo?.update(delivered: world.delivered.count, total: world.city.houses.count,
                               animated: !reduced && !first && steps > 0 && steps <= 8)
            previousMode = reduced
            lastTick = tick
        }
        let seat = rig.seatOffset
        positionLights(at: seat)
        light.alpha = world.boostRemaining > 0 && !ghost ? 1 : 0.42 + rig.speed * 0.30
        if let santaClock {
            let armed = world.dangerousEchoes.contains(index - 1)
            node.alpha = armed ? 1 : 0.42
            rim.isHidden = !armed
            // Both clocks stay upright. The seat offset already includes
            // the shorter harness and its bend through each turn.
            santaClock.position = (seat + Vec2(x: 27, y: -24)).cg
            santaClock.isHidden = !armed
            plume.alpha = armed ? (world.echoes.count > 3 ? 0.44 : 0.66) : 0.25
            if armed {
                let leader = world.prediction(for: index - 1)
                let santa = world.prediction(for: index - 1, santa: true)
                rim.fillColor = UIColor(winter: leader.isEmpty ? 0xdaffff : 0xffc667, 0.96)
                santaClock.fillColor = UIColor(winter: santa.isEmpty ? 0xdaffff : 0xffc667, 0.96)
                if leader.count > 1 || santa.count > 1 {
                    let path = CGMutablePath()
                    for preview in [leader, santa] {
                        for (i, p) in preview.enumerated() {
                            if i % 4 == 0 { path.move(to: p.cg) } else { path.addLine(to: p.cg) }
                        }
                    }
                    future.path = path
                    future.isHidden = false
                }
            }
        } else {
            let milk = world.treats.milk == .held
            let ready = !world.hasStarted
            let active = world.phase == .playing
            let phase = reduced ? 0 : (clock / (ready ? 1.55 : 2.05)).truncatingRemainder(dividingBy: 1)
            let breath = reduced ? 0.55 : 0.5 - 0.5 * cos(phase * 2 * .pi)
            let size = ready ? 1.08 + 0.12 * breath : 0.93 + 0.08 * breath
            let color = UIColor(winter: milk ? 0x95edff : world.protected ? 0xffffec : 0xffdc79)
            rim.strokeColor = color
            rim.isHidden = !active
            rim.setScale(size)
            rim.alpha = ready || milk || world.protected ? 1 : 0.73 + 0.24 * breath
            rim.glowWidth = ready || world.protected || milk ? 4 : 1.5
            cueOutline?.isHidden = !active
            cueOutline?.setScale(size)
            cueWave?.isHidden = !ready || reduced || !active
            cueWave?.setScale(1.1 + phase * 0.76)
            cueWave?.alpha = 0.7 * sin(.pi * phase)
            cueGlint?.alpha = ready ? 1 : 0.5 + 0.4 * breath
        }
        wake.draw(path: seatPath, tick: tick, head: position + seat, boost: !ghost && world.boostRemaining > 0,
                  busy: world.echoes.count > 3, reduced: reduced)
    }

    private func positionLights(at seat: Vec2) {
        let course = rig.hullCourse
        let forward = Vec2(x: cos(course), y: sin(course))
        shadow.position = (seat + Vec2(x: 7, y: -24) + forward * 8).cg
        shadow.zRotation = course
        light.position = (seat - forward * 23).cg
    }

    /// Once the last parcel lands there is no more steering input. Keep the
    /// team galloping into a climbing turn as the watch closes over the city.
    func depart() {
        rim.isHidden = true
        santaClock?.isHidden = true
        cueOutline?.isHidden = true
        cueWave?.isHidden = true
        plume.run(.fadeOut(withDuration: 0.62))
        future.run(.fadeOut(withDuration: 0.12))
        let duration = ghost ? 1.48 : 2.86
        let climb = SKAction.customAction(withDuration: duration) { [weak self] node, elapsed in
            MainActor.assumeIsolated {
                guard let self else { return }
                let progress = min(1, Double(elapsed) / duration)
                while self.departureTick < Int(elapsed * 60) {
                    self.departureTick += 1
                    let towardCenter = (500 - node.position.x) * 0.002
                    let goal = Vec2(x: towardCenter, y: 1).normalized()
                    self.rig.advance(by: goal * 4.8)
                    let direction = Vec2(x: cos(self.rig.heading), y: sin(self.rig.heading))
                    let step = direction * (4.4 * node.xScale)
                    node.position = CGPoint(x: node.position.x + step.x, y: node.position.y + step.y)
                }
                self.team.pose(self.rig, idle: self.idle, reduced: false)
                self.positionLights(at: self.rig.seatOffset)
                node.setScale(1 - 0.82 * progress * progress)
                node.alpha = min(1, (1 - progress) * 3)
            }
        }
        node.run(climb)
    }
}

@MainActor
final class AirModel {
    let root=SKNode()
    private let fuselage=SKNode()
    private let entryHeading: Vec2
    let rotor=SKNode()
    let warning:SKShapeNode
    var sounded=false
    init(_ route:Airway) {
        entryHeading = (route.end - route.start).normalized()
        let key = switch route.kind {
        case .jet: "jet"
        case .seaplane: "float"
        case .helicopter: "heli"
        default: "plane"
        }
        let shadow=root.disc(41,0x102339,at:Vec2(x:6,y:-22),z:-2)
        shadow.yScale=0.6; shadow.alpha=0.39
        root.addChild(fuselage)
        fuselage.art(key,126)
        fuselage.addChild(rotor)
        rotor.zPosition=2
        if route.kind == .helicopter {
            rotor.position = CGPoint(x: 4, y: 18)
            for angle in [0.0,Double.pi/2] {
                let blade=SKShapeNode(rectOf:CGSize(width:145,height:6),cornerRadius:3)
                blade.zRotation=angle; blade.strokeColor = .clear; blade.fillColor=UIColor(winter:0x27465a)
                rotor.addChild(blade)
            }
        } else if route.kind == .jet {
            for i in [-1.0,1.0] {
                let contrail=fuselage.disc(65,0xe0f3ff,at:Vec2(x:-102,y:14*i),z:-1)
                contrail.yScale=0.044;contrail.alpha=0.75
            }
        } else {
            rotor.position.x=route.kind == .seaplane ? 54 : 52
            let prop=rotor.disc(24,0xffefce)
            prop.xScale=0.16
        }
        let lamp=fuselage.disc(6,0xff9c40,at:Vec2(x:38,y:0),z:3)
        lamp.run(.repeatForever(.sequence([.fadeAlpha(to:0.1,duration:0.37),.fadeIn(withDuration:0.24)])))
        let line=CGMutablePath()
        line.move(to:CGPoint(x:49,y:0));line.addLine(to:CGPoint(x:260,y:0))
        warning=SKShapeNode(path:line.copy(dashingWithPhase:0,lengths:[16,12]))
        warning.strokeColor=UIColor(winter:0xffcf83)
        warning.lineWidth=6
        fuselage.addChild(warning)
        root.isHidden=true
        root.zPosition=45
    }
    func show(_ craft:Aircraft, clock:Double) {
        root.isHidden=false
        root.position=craft.position.cg
        root.setScale(craft.warning ? 0.7 : 1)
        root.alpha = craft.warning ? 0.62 : 1
        // Keep the shadow below the craft and roll into the turn without
        // flipping the artwork each time its nose crosses vertical.
        fuselage.zRotation=atan2(craft.velocity.y,craft.velocity.x)
        let heading=craft.velocity.normalized()
        let alignment=entryHeading.x*heading.x + entryHeading.y*heading.y
        let bank=1 - 0.09 * (1 - alignment)
        fuselage.yScale=entryHeading.x < 0 ? -bank : bank
        warning.isHidden = !craft.warning
        if craft.kind == .helicopter {rotor.zRotation=clock*32}
        else {rotor.yScale=cos(clock*50)}
        if !sounded && craft.warning {
            WinterSound.shared.play(.plane,pan:craft.velocity.x>0 ? -0.8 : 0.8,rate:craft.kind == .jet ? 1.4 : 1)
            sounded=true
        }
    }
}
