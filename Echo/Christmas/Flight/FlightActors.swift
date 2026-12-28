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
        warmth=root.halo(radius:129,color:0xff9626,at:Vec2(x:0,y:-56),z:2)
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
        let trim=root.disc(31,0xfff3ce,z:4)
        trim.strokeColor=UIColor(winter:0x8c3425)
        trim.lineWidth=3
        trim.name="trim"
        ribbon=root.art("parcel",64,z:5)
    }
    func set(_ on:Bool, animated:Bool) {
        guard delivered != on else { return }
        delivered=on
        root.childNode(withName:"trim")?.isHidden=on
        ribbon.isHidden=on
        for node in [lit,warmth] {node.removeAllActions()}
        if on && animated {
            lit.run(.sequence([.wait(forDuration:0.18),.fadeIn(withDuration:0.22)]))
            warmth.run(.sequence([.wait(forDuration:0.28),.fadeAlpha(to:0.78,duration:0.28)]))
        } else {lit.alpha=on ? 1 : 0; warmth.alpha=on ? 0.78 : 0}
    }
}

@MainActor
final class Sleigh {
    let node=SKNode()
    let turn=SKNode()
    let shadow:SKShapeNode
    let shell:SKSpriteNode
    let deer:SKSpriteNode
    let light:SKSpriteNode
    let plume=SKShapeNode()
    let future=SKShapeNode()
    let rim:SKShapeNode
    let ghost:Bool
    var heading=0.0
    init(_ sky:SKNode, index:Int, decoration:Int) {
        ghost=index>0
        let tint=ghost ? 0xbdefff : 0xffd06a
        node.zPosition=ghost ? 50 : 60
        sky.addChild(node)
        shadow=node.disc(42,0x08263d,at:Vec2(x:8,y:-18),z:-2)
        shadow.yScale=0.66
        shadow.alpha=0.46
        node.addChild(turn)
        light=turn.halo(radius:ghost ? 62 : 83,color:tint,z:-1)
        light.alpha=0.58
        let harness=SKShapeNode(rectOf:CGSize(width:51,height:3),cornerRadius:1)
        harness.fillColor=UIColor(winter:tint)
        harness.strokeColor = .clear
        harness.position.x=43
        turn.addChild(harness)
        deer=turn.art(ghost ? "frostDeer" : "deer",ghost ? 40 : 50,at:Vec2(x:64,y:0),z:1)
        shell=turn.art(ghost ? "past" : "sleigh",ghost ? 84 : 102,z:2)
        rim=turn.ring(ghost ? 20 : 30,ghost ? 0x225e88 : 0xffecad,4,z:4)
        if ghost {
            let hands=CGMutablePath()
            hands.move(to:CGPoint(x:0,y:14)); hands.addLine(to:.zero); hands.addLine(to:CGPoint(x:10,y:0))
            let glyph=SKShapeNode(path:hands)
            glyph.strokeColor=UIColor(winter:0x184f6b); glyph.lineWidth=4; glyph.zPosition=5
            turn.addChild(glyph)
        }
        let trailColor = decoration == 1 ? 0xffffff : (decoration == 4 ? 0xffaf45 : 0xffdd94)
        plume.strokeColor=UIColor(winter:ghost ? 0xd6f7ff : trailColor)
        plume.lineWidth=ghost ? 5 : 7
        plume.lineCap = .round
        plume.glowWidth=ghost ? 1.8 : 3.8
        plume.zPosition=36
        sky.addChild(plume)
        future.strokeColor = UIColor(winter:0xffe1af)
        future.lineWidth=6
        future.zPosition=44
        sky.addChild(future)
        future.isHidden=true
    }
    func update(at position:Vec2, tick:Int, index:Int, world:FlightWorld, clock:Double, reduced:Bool) {
        let valid=tick>=0 && tick<world.path.count
        node.isHidden = !valid
        plume.isHidden = !valid
        future.isHidden = true
        guard valid else {return}
        node.position=position.cg
        let moving=world.path[tick]-world.path[max(0,tick-3)]
        if moving.length>0.1 {
            let angle=atan2(moving.y,moving.x)
            let diff=angle-heading
            heading += atan2(sin(diff),cos(diff)) * (reduced ? 1 : 0.39)
        } else if tick==0, let h=world.city.houses.first {
            heading=atan2(h.position.y-position.y,h.position.x-position.x)
        }
        turn.zRotation=heading
        turn.yScale=cos(heading)<0 ? -1 : 1
        deer.position.y=reduced ? 0 : sin(16*clock+Double(index)*1.4)*3
        deer.zRotation=reduced ? 0 : sin(13*clock+Double(index))*0.10
        node.alpha=ghost && !world.dangerousEchoes.contains(index-1) ? 0.49 : 1
        if !ghost {
            light.alpha=world.boostRemaining>0 ? 1 : 0.52
            rim.isHidden = !world.protected
            rim.alpha=0.75+sin(clock*13)*0.24
            if let bump=world.lastTumbleTick, tick-bump<48, !reduced {
                shell.position.y=14*sin(.pi*Double(tick-bump)/48)
                shell.zRotation=0.2*sin(.pi*Double(tick-bump)/24)
            } else if world.phase != .crashed { shell.position.y=0; shell.zRotation=0 }
        }
        let trail=CGMutablePath()
        let length = ghost ? (world.echoes.count>3 ? 24 : 36) : (world.boostRemaining>0 ? 66 : 39)
        for i in max(0,tick-length)...tick {
            let p=world.path[i].cg
            if i==max(0,tick-length) || (ghost && i%5<2) {trail.move(to:p)} else {trail.addLine(to:p)}
        }
        plume.path=trail
        if ghost {
            let preview=world.prediction(for:index-1)
            if preview.count>1 {
                let path=CGMutablePath()
                for (i,p) in preview.enumerated() {
                    if i%4==0 {path.move(to:p.cg)} else {path.addLine(to:p.cg)}
                }
                future.path=path; future.isHidden=false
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
            rotor.position.x=46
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
        warning.isHidden = !craft.warning
        if craft.kind == .helicopter {rotor.zRotation=clock*32}
        else {rotor.yScale=cos(clock*50)}
        if !sounded && craft.warning {
            WinterSound.shared.play(.plane,pan:craft.velocity.x>0 ? -0.8 : 0.8,rate:craft.kind == .jet ? 1.4 : 1)
            sounded=true
        }
    }
}
