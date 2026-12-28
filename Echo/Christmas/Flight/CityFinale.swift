import SpriteKit

@MainActor
enum CityFinale {
    static func animate(_ city: City, in root: SKNode, center p: Vec2) {
        let plan = TownLayout.plan(city)
        let accent = plan.tint
        let honey = 0xffb53b
        let start = 0.38

        func ignite(_ point: Vec2, _ color: Int, _ delay: Double, paper: Bool = false) {
            let light = root.halo(radius: paper ? 39 : 31, color: color, at: point, z: 8)
            let glass = light.disc(paper ? 8 : 4.8, paper ? color : 0xffedba, z: 1)
            if paper {
                glass.yScale = 1.4
                glass.disc(4, 0xffdb8d, z: 1)
                glass.disc(2, 0x934629, at: Vec2(x: 0, y: 8), z: 2)
            }
            light.alpha = 0
            light.setScale(0.45)
            let rise = SKAction.scale(to: 1.20, duration: 0.18)
            rise.timingMode = .easeOut
            light.run(.sequence([.wait(forDuration: delay),
                                 .group([rise, .fadeIn(withDuration: 0.15)]),
                                 .scale(to: 0.88, duration: 0.30)]))
            if paper {
                light.run(.sequence([.wait(forDuration: delay), .moveBy(x: 4, y: 15, duration: 1.65)]))
            }
        }
        func lamps(_ count: Int, _ origin: Vec2, _ delta: Vec2, _ tint: Int = 0xffb53b, paper: Bool = false) {
            for i in 0..<count {
                ignite(origin + delta * Double(i), tint, start + 0.038 * Double(i), paper: paper)
            }
        }
        func reflection(_ point: Vec2, color: Int) {
            for i in 0..<8 {
                let q = point + Vec2(x: 5 * sin(Double(i) * 2.6), y: -Double(i) * 9)
                let glint = root.halo(radius: 25, color: color, at: q, z: 6)
                glint.size = CGSize(width: 51 - i * 4, height: 10)
                glint.alpha = 0
                glint.run(.sequence([.wait(forDuration: start + 0.055 * Double(i)),
                                     .fadeAlpha(to: 0.88, duration: 0.17),
                                     .group([.scaleX(to: 0.47, duration: 1.5), .fadeAlpha(to: 0.24, duration: 1.5)])]))
            }
        }
        func move(_ kind: TownMiniature.Kind, _ origin: Vec2, _ delta: Vec2, _ width: Double,
                  _ color: Int, delay: Double = 0, bend: Double = 0) {
            let carrier = SKNode()
            carrier.position = origin.cg
            carrier.zPosition = 10
            carrier.alpha = 0
            root.addChild(carrier)
            let halo = carrier.halo(radius: width * 0.68, color: color, at: Vec2(x: width * 0.22, y: 0), z: -1)
            halo.alpha = 0.80
            let actor = TownMiniature.make(kind, width: width)
            carrier.addChild(actor)
            let track = CGMutablePath()
            track.move(to: origin.cg)
            let sideways = Vec2(x: -delta.y, y: delta.x).normalized()
            track.addQuadCurve(to: (origin + delta).cg, control: (origin + delta * 0.5 + sideways * bend).cg)
            let path = SKAction.follow(track, asOffset: false, orientToPath: true, duration: 1.86)
            path.timingMode = .easeInEaseOut
            carrier.run(.sequence([.wait(forDuration: start + delay), .group([path, .fadeIn(withDuration: 0.15)])]))
            if kind == .walker || kind == .cat || kind == .skater {
                actor.run(.repeat(.sequence([.moveBy(x: 0, y: 2, duration: 0.13),
                                             .moveBy(x: 0, y: -2, duration: 0.13)]), count: 9))
            }
        }
        func wheel(_ r: Double, center: Vec2, lights: Int = 10, spokes: Bool = true) {
            let rim = root.ring(r, 0xfcc872, 3.1, z: 9)
            rim.position = center.cg
            rim.alpha = 0
            let supports = CGMutablePath()
            for i in 0..<lights {
                let a = Double(i) * .pi * 2 / Double(lights)
                let q = Vec2(x: r * cos(a), y: r * sin(a))
                supports.move(to: .zero)
                supports.addLine(to: q.cg)
                let lamp = rim.halo(radius: min(22, r * 0.32), color: i.isMultiple(of: 2) ? honey : accent, at: q, z: 2)
                lamp.disc(min(6.7, r * 0.11), 0xffefb1, z: 1)
            }
            if spokes {
                let frame = SKShapeNode(path: supports)
                frame.strokeColor = UIColor(winter: 0xffdb94, 0.80)
                frame.lineWidth = 1.6
                rim.addChild(frame)
                rim.disc(5, 0xffcd76, z: 3)
            }
            rim.run(.sequence([.wait(forDuration: start), .group([.fadeIn(withDuration: 0.20),
                                                                   .rotate(byAngle: .pi / 4, duration: 1.64)])]))
        }
        func ropeway(_ from: Vec2, _ to: Vec2, pair: Bool) {
            let path = CGMutablePath()
            path.move(to: from.cg)
            path.addLine(to: to.cg)
            let line = SKShapeNode(path: path)
            line.strokeColor = UIColor(winter: 0xffdaa5)
            line.lineWidth = 2.4
            line.alpha = 0
            root.addChild(line)
            line.run(.sequence([.wait(forDuration: start), .fadeAlpha(to: 0.75, duration: 0.17)]))
            let shift = Vec2(x: 9, y: -9)
            move(.cabin, from + shift, to - from, 69, 0xff8952)
            if pair { move(.cabin, to - shift, from - to, 62, 0x98d6ff) }
        }
        func bell() {
            let body = TownMiniature.make(.bell, width: 54)
            body.zPosition = 12
            body.position = (p - Vec2(x: 0, y: 6)).cg
            body.anchorPoint = CGPoint(x: 0.5, y: 0.77)
            body.alpha = 0
            root.addChild(body)
            let sway = SKAction.rotate(toAngle: 0.4, duration: 0.32)
            let back = SKAction.rotate(toAngle: -0.4, duration: 0.32)
            sway.timingMode = .easeInEaseOut
            back.timingMode = .easeInEaseOut
            body.run(.sequence([.wait(forDuration: start), .fadeIn(withDuration: 0.15),
                                .repeat(.sequence([sway, back]), count: 3), .rotate(toAngle: 0, duration: 0.3)]))
        }

        switch city.number {
        case 1:
            lamps(9, p + Vec2(x: -42, y: 41), Vec2(x: 4, y: -19))
            reflection(p - Vec2(x: 8, y: 113), color: accent)
            move(.skater, p - Vec2(x: 98, y: 169), Vec2(x: 158, y: 33), 47, accent, bend: 49)
        case 2:
            lamps(7, p - Vec2(x: 8, y: 70), Vec2(x: 1, y: 21))
            move(.walker, p - Vec2(x: 104, y: 104), Vec2(x: 91, y: -23), 48, honey)
            move(.walker, p + Vec2(x: 88, y: -145), Vec2(x: -82, y: 14), 40, honey, delay: 0.15)
        case 3:
            move(.ferry, p - Vec2(x: 168, y: 120), Vec2(x: 228, y: 26), 91, honey, bend: 33)
            reflection(p - Vec2(x: 99, y: 86), color: honey)
        case 4:
            lamps(10, p + Vec2(x: -109, y: -62), Vec2(x: 23, y: 11))
            reflection(p + Vec2(x: 54, y: 4), color: accent)
        case 5:
            ropeway(p - Vec2(x: 172, y: 80), p + Vec2(x: -76, y: 103), pair: false)
        case 6:
            lamps(14, p - Vec2(x: 180, y: 93), Vec2(x: 28, y: 8))
            move(.walker, p - Vec2(x: 140, y: 127), Vec2(x: 143, y: 43), 46, accent)
        case 7:
            lamps(8, p - Vec2(x: 84, y: 57), Vec2(x: 24, y: 0))
            move(.ferry, p - Vec2(x: 142, y: 125), Vec2(x: 264, y: -20), 94, honey)
        case 8:
            move(.ferry, p - Vec2(x: 28, y: 156), Vec2(x: 76, y: 230), 82, 0x68f9b6, bend: -33)
            reflection(p - Vec2(x: 71, y: 46), color: honey)
        case 9:
            wheel(27, center: p, spokes: false)
            bell()
        case 10:
            lamps(16, p - Vec2(x: 161, y: 40), Vec2(x: 19, y: -16))
            reflection(p + Vec2(x: 108, y: -276), color: honey)
        case 11:
            wheel(43, center: p - Vec2(x: 75, y: 104), lights: 8)
            reflection(p - Vec2(x: 73, y: 151), color: accent)
        case 12:
            for i in 0...4 {
                let start = p - Vec2(x: 134 + Double(i) * 54, y: 85)
                move(.coach, start, Vec2(x: 348, y: 0), 78, honey)
            }
        case 13:
            lamps(8, p - Vec2(x: 90, y: 144), Vec2(x: 25, y: 3), 0xff7433, paper: true)
            move(.walker, p + Vec2(x: 77, y: -172), Vec2(x: -101, y: 1), 45, accent)
        case 14:
            wheel(31, center: p)
            lamps(4, p - Vec2(x: 32, y: 46), Vec2(x: 20, y: 0))
        case 15:
            wheel(77, center: p - Vec2(x: 0, y: 69))
        case 16:
            lamps(10, p + Vec2(x: 20, y: 28), Vec2(x: -15, y: -26))
            move(.skater, p - Vec2(x: 126, y: 203), Vec2(x: 167, y: 51), 45, honey, bend: -61)
        case 17:
            let glint = root.halo(radius: 58, color: honey, at: p - Vec2(x: 100, y: 10), z: 9)
            glint.alpha = 0
            glint.xScale = 0.52
            glint.run(.sequence([.wait(forDuration: start), .fadeIn(withDuration: 0.18),
                                 .moveBy(x: 187, y: 15, duration: 1.30), .fadeOut(withDuration: 0.24)]))
            lamps(5, p - Vec2(x: 52, y: 31), Vec2(x: 27, y: 3))
        case 18:
            lamps(10, p - Vec2(x: 104, y: 101), Vec2(x: 23, y: -6))
            reflection(p - Vec2(x: 7, y: 132), color: honey)
        case 19:
            move(.gondola, p - Vec2(x: 119, y: 115), Vec2(x: 210, y: 75), 107, honey, bend: -31)
            move(.gondola, p + Vec2(x: 105, y: -20), Vec2(x: -203, y: -46), 97, accent, bend: -42)
        case 20:
            wheel(52, center: p - Vec2(x: 0, y: 24), spokes: false)
            wheel(79, center: p - Vec2(x: 0, y: 24), lights: 16, spokes: false)
        case 21:
            lamps(8, p - Vec2(x: 80, y: 82), Vec2(x: 23, y: -13), 0x96e4ff)
            move(.walker, p - Vec2(x: 88, y: 148), Vec2(x: 88, y: -22), 40, accent)
        case 22:
            move(.tram, p - Vec2(x: 96, y: 150), Vec2(x: 200, y: 168), 105, 0xffc635)
        case 23:
            move(.ferry, p + Vec2(x: 80, y: -106), Vec2(x: 66, y: 192), 106, accent, bend: -55)
            reflection(p + Vec2(x: 56, y: -83), color: honey)
        case 24:
            lamps(6, p - Vec2(x: 80, y: 119), Vec2(x: 31, y: 3))
            move(.cat, p - Vec2(x: 108, y: 147), Vec2(x: 172, y: 4), 57, honey, bend: 21)
        case 25:
            lamps(12, p - Vec2(x: 135, y: 128), Vec2(x: 25, y: 3), 0xff7538, paper: true)
        case 26:
            for i in 0...4 {
                let point = p - Vec2(x: 130, y: 111 + Double(i) * 22)
                move(.walker, point, Vec2(x: 174, y: -147), 43, 0xc5f4ba, delay: 0.05 * Double(i))
            }
        case 27:
            lamps(10, p - Vec2(x: 91, y: 186), Vec2(x: 19, y: 12))
            move(.ferry, p - Vec2(x: 112, y: 232), Vec2(x: 202, y: 121), 88, accent, bend: -23)
        case 28:
            ropeway(p - Vec2(x: 130, y: 93), p + Vec2(x: 74, y: 41), pair: true)
        case 29:
            lamps(11, p, Vec2(x: 3, y: -20))
            reflection(p - Vec2(x: -33, y: 212), color: honey)
            move(.ferry, p - Vec2(x: 164, y: 154), Vec2(x: 174, y: -54), 107, honey, bend: -38)
        default:
            for side in [-1.0, 1.0] {
                lamps(15, p + Vec2(x: side * 272, y: 116), Vec2(x: -side * 18, y: -10), 0xff983b, paper: true)
            }
        }
    }
}
#if DEBUG
@MainActor
final class FlightDemo {
    let enabled:Bool
    let correction:Bool
    let haltTick:Int?
    var goals:[Vec2]
    var index=0
    var elapsed=0.0,carry=0.0,crashTime=0.0
    let sheet:Bool
    init?(_ city:City) {
        let args=CommandLine.arguments
        sheet=args.contains("-citySheet")
        guard sheet || (args.firstIndex(of:"-santa").map { args.indices.contains($0+1) && args[$0+1]==city.id } ?? false) else { return nil }
        enabled=sheet || args.contains("-fly") || args.contains("-freeze")

        correction=args.contains("-mistake")
        if sheet {
            haltTick = args.contains("-beforeSheet") ? 0 : city.echoTicks + 95
        } else if let j=args.firstIndex(of:"-freeze"),args.indices.contains(j+1) {
            haltTick=Int(args[j+1])
        } else {
            haltTick=nil
        }
        goals=city.houses.map(\.position)
        if args.contains("-via"),city.id=="nyc",let star=city.starPosition {goals.insert(star,at:7)}
    }
    func update(scene:FlightScene,dt:Double) {
        let world=scene.world
        if scene.halted || world.phase == .won {return}
        if world.phase == .crashed {
            crashTime+=dt
            if correction,crashTime>1.55,world.rewinds==0 {index=1;scene.onRewind?()}
            return
        }
        elapsed+=dt
        if haltTick==nil && elapsed<1.05 {return}
        carry += min(dt,0.2)
        let count=haltTick == nil ? Int(carry*60) : min(1800,max(0,(haltTick ?? 0)-world.tickIndex))
        carry -= Double(count)/60
        guard count>0 else{return}
        for _ in 0..<count where world.phase == .playing {
            if index+1<goals.count,world.player.distance(to:goals[index])<=18 { index+=1 }
            let point=correction && world.rewinds==0 && world.tickIndex>=244 ? goals[0] : goals[index]
            scene.handle(world.step(dt:1.0/60,target:point))
        }
    }
}
#endif
