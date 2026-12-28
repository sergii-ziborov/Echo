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
        ribbon=root.art("parcel",55,z:5)
    }
    func set(_ on:Bool, animated:Bool) {
        guard delivered != on else { return }
        delivered=on
        root.childNode(withName:"trim")?.isHidden=on
        ribbon.isHidden=on
        for node in [lit,warmth] {node.removeAllActions()}
        if on && animated {
            lit.run(.sequence([.wait(forDuration:0.21),.fadeIn(withDuration:0.22)]))
            warmth.run(.sequence([.wait(forDuration:0.31),.fadeAlpha(to:0.67,duration:0.28)]))
        } else {lit.alpha=on ? 1 : 0; warmth.alpha=on ? 0.67 : 0}
    }
}

@MainActor
final class Sleigh {
    let node = SKNode()
    private let turn = SKNode()
    private let shadow: SKSpriteNode
    let shell: SKSpriteNode
    private let lead: SKSpriteNode
    private let companion: SKSpriteNode?
    private let light: SKSpriteNode
    private let wake: SleighWake
    var plume: SKNode { wake.root }
    private let future = SKShapeNode()
    private let rim: SKShapeNode
    private let ghost: Bool
    private var heading = 0.0
    private var lastTick = -1
    private var reins: [SKSpriteNode] = []
    private var side: Double = 1

    init(_ sky: SKNode, index: Int, decoration: Int) {
        ghost = index > 0
        let tint = ghost ? 0xa5edff : 0xffb33d
        node.zPosition = ghost ? 50 : 60
        sky.addChild(node)
        shadow = SKSpriteNode(texture: SpritePaint.halo, color: UIColor(winter: 0x02152a),
                              size: CGSize(width: ghost ? 122 : 168, height: 84))
        shadow.colorBlendFactor = 1
        shadow.alpha = ghost ? 0.48 : 0.74
        shadow.zPosition = -2
        node.addChild(shadow)
        node.addChild(turn)
        light = turn.halo(radius: ghost ? 76 : 106, color: tint, at: Vec2(x: -21, y: -3), z: -1)
        light.alpha = 0.64
        lead = turn.art(ghost ? "frostDeer" : "deer", ghost ? 51 : 61, at: Vec2(x: 73, y: 0), z: 1)
        companion = ghost ? nil : turn.art("deer", 58, at: Vec2(x: 65, y: -18), z: 1.1)
        shell = turn.art(ghost ? "past" : "sleigh", ghost ? 87 : 107, z: 2)
        rim = turn.ring(ghost ? 19 : 34, ghost ? 0x174864 : 0xffedbc, 3.6, z: 4)
        if ghost {
            let hands = CGMutablePath()
            hands.move(to: CGPoint(x: 0, y: 13))
            hands.addLine(to: .zero)
            hands.addLine(to: CGPoint(x: 10, y: -2))
            let glyph = SKShapeNode(path: hands)
            glyph.strokeColor = UIColor(winter: 0x174864)
            glyph.lineCap = .round
            glyph.lineWidth = 4
            glyph.zPosition = 5
            rim.addChild(glyph)
        }
        wake = SleighWake(ghost: ghost, decoration: decoration)
        sky.addChild(wake.root)
        for _ in 0..<(ghost ? 1 : 2) {
            let rein = SKSpriteNode(color: UIColor(winter: ghost ? 0xdafaff : 0x662015),
                                    size: CGSize(width: 44, height: 4.6))
            rein.zPosition = 0.4
            let thread = SKSpriteNode(color: UIColor(winter: ghost ? 0x99ccf2 : 0xffdc79),
                                      size: CGSize(width: 44, height: 2.4))
            thread.position.y = 0.7
            rein.addChild(thread)
            reins.append(rein)
            turn.addChild(rein)
        }
        future.strokeColor = UIColor(winter: 0xffe1af)
        future.lineWidth = 6
        future.lineCap = .round
        future.zPosition = 44
        sky.addChild(future)
        future.isHidden = true
    }

    func update(at position: Vec2, tick: Int, index: Int, world: FlightWorld, clock: Double, reduced: Bool) {
        let valid = tick >= 0 && tick < world.path.count
        node.isHidden = !valid
        plume.isHidden = !valid
        future.isHidden = true
        guard valid else { lastTick = -1; return }
        node.position = position.cg
        let travel = world.path[tick] - world.path[max(0, tick - 4)]
        let speed = min(1, travel.length / 16)
        var bank = 0.0
        let steps = tick - lastTick
        if travel.length > 0.1 {
            let angle = atan2(travel.y, travel.x)
            let difference = atan2(sin(angle - heading), cos(angle - heading))
            let snap = reduced || lastTick < 0 || steps > 8 || steps < 0
            heading += difference * (snap ? 1 : 1 - pow(0.67, Double(steps)))
            if !snap { bank = min(1, max(-1, difference)) }
        } else if tick == 0, let house = world.city.houses.first {
            heading = atan2(house.position.y - position.y, house.position.x - position.x)
        }
        lastTick = tick
        turn.zRotation = heading
        // Hysteresis keeps a nearly vertical flight from flipping every frame.
        if abs(cos(heading)) > 0.16 { side = cos(heading) > 0 ? 1 : -1 }
        turn.yScale = side * (1 - 0.09 * abs(bank))
        let gait = reduced ? 0 : (world.hasStarted ? Double(tick) / 60 : clock) * 14 + Double(index) * 1.7
        let bob = reduced ? 0 : sin(gait) * (0.6 + speed * 3.4)
        // Preserve the side profile of the toys even on north/south legs.
        // The hitch follows the complete heading, the body pitches only partly.
        let climb = asin(min(1, max(-1, sin(heading))))
        let pitch = (side > 0 ? climb * 0.38 : .pi - climb * 0.38) - heading
        let bodyAngle = side * atan2(sin(pitch), cos(pitch))
        let offset = -bank * side * 8
        shadow.position = CGPoint(x: 8 + cos(heading) * 12, y: -23 - bob * 0.5)
        shadow.zRotation = heading
        lead.position = CGPoint(x: (ghost ? 70 : 87) + 3 * speed * cos(gait), y: (ghost ? 0 : 20) + bob + offset)
        lead.zRotation = bodyAngle * 0.81 + (reduced ? 0 : 0.13 * sin(gait - 0.6) + side * bank * 0.3)
        companion?.position = CGPoint(x: 80 - 3 * speed * cos(gait), y: -20 - bob + offset)
        companion?.zRotation = bodyAngle * 0.81 + (reduced ? 0 : -0.12 * sin(gait - 0.3) + side * bank * 0.3)
        for (i, rein) in reins.enumerated() {
            let anchor = Vec2(x: 23, y: ghost ? 0 : (i == 0 ? 9 : -9))
            let p = i == 0 ? lead.position : (companion?.position ?? .zero)
            let end = Vec2(x: p.x - 5, y: p.y)
            let axis = end - anchor
            rein.position = anchor.lerp(end, 0.5).cg
            rein.zRotation = atan2(axis.y, axis.x)
            rein.xScale = axis.length / 44
        }
        node.alpha = ghost && !world.dangerousEchoes.contains(index - 1) ? 0.52 : 1
        if !ghost {
            light.alpha = world.boostRemaining > 0 ? 1 : 0.42 + speed * 0.30
            rim.isHidden = !world.protected
            rim.alpha = reduced ? 0.9 : 0.75 + sin(clock * 13) * 0.24
            if let bump = world.lastTumbleTick, tick - bump < 48, !reduced {
                shell.position.y = 14 * sin(.pi * Double(tick - bump) / 48)
                shell.zRotation = bodyAngle + 0.2 * sin(.pi * Double(tick - bump) / 24)
            } else if world.phase != .crashed {
                shell.position.y = bob * 0.35
                shell.zRotation = bodyAngle - side * bank * 0.14
            }
        } else {
            shell.zRotation = bodyAngle
            rim.zRotation = bodyAngle
        }
        wake.draw(path: world.path, tick: tick, head: position, boost: !ghost && world.boostRemaining > 0,
                  busy: world.echoes.count > 3, reduced: reduced)
        if ghost {
            let preview = world.prediction(for: index - 1)
            if preview.count > 1 {
                let path = CGMutablePath()
                for (i, p) in preview.enumerated() {
                    if i % 4 == 0 { path.move(to: p.cg) } else { path.addLine(to: p.cg) }
                }
                future.path = path
                future.isHidden = false
            }
        }
    }
}

@MainActor
final class AirModel {
    let root=SKNode()
    let rotor=SKNode()
    let warning:SKShapeNode
    var sounded=false
    init(_ route:Airway) {
        let key = switch route.kind {
        case .jet: "jet"
        case .seaplane: "float"
        case .helicopter: "heli"
        default: "plane"
        }
        let shadow=root.disc(41,0x102339,at:Vec2(x:6,y:-22),z:-2)
        shadow.yScale=0.6; shadow.alpha=0.39
        root.art(key,126)
        root.addChild(rotor)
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
                let contrail=root.disc(65,0xe0f3ff,at:Vec2(x:-102,y:14*i),z:-1)
                contrail.yScale=0.044;contrail.alpha=0.75
            }
        } else {
            rotor.position.x=route.kind == .seaplane ? 54 : 52
            let prop=rotor.disc(24,0xffefce)
            prop.xScale=0.16
        }
        let lamp=root.disc(6,0xff9c40,at:Vec2(x:38,y:0),z:3)
        lamp.run(.repeatForever(.sequence([.fadeAlpha(to:0.1,duration:0.37),.fadeIn(withDuration:0.24)])))
        let line=CGMutablePath()
        line.move(to:CGPoint(x:49,y:0));line.addLine(to:CGPoint(x:260,y:0))
        warning=SKShapeNode(path:line.copy(dashingWithPhase:0,lengths:[16,12]))
        warning.strokeColor=UIColor(winter:0xffcf83)
        warning.lineWidth=6
        root.addChild(warning)
        root.isHidden=true
        root.zPosition=45
    }
    func show(_ craft:Aircraft, clock:Double) {
        root.isHidden=false
        root.position=craft.position.cg
        root.zRotation=atan2(craft.velocity.y,craft.velocity.x)
        root.setScale(craft.warning ? 0.7 : 1)
        if craft.velocity.x < 0 { root.yScale *= -1 }
        warning.isHidden = !craft.warning
        if craft.kind == .helicopter {rotor.zRotation=clock*32}
        else {rotor.yScale=cos(clock*50)}
        if !sounded && craft.warning {
            WinterSound.shared.play(.plane,pan:craft.velocity.x>0 ? -0.8 : 0.8,rate:craft.kind == .jet ? 1.4 : 1)
            sounded=true
        }
    }
}
