import SpriteKit

@MainActor
enum CityFinale {
    static func animate(_ city:City,in root:SKNode,center p:Vec2) {
        func lamps(_ count:Int,_ origin:Vec2,_ delta:Vec2,_ tint:Int=0xffb53b) {
            for i in 0..<count {
                let point=origin+delta*Double(i)
                let flame=root.halo(radius:36,color:tint,at:point)
                flame.disc(5,0xffe29e,z:1)
                flame.alpha=0
                flame.run(.sequence([.wait(forDuration:0.38+0.038*Double(i)),.fadeIn(withDuration:0.16)]))
            }
        }
        func boat(_ start:Vec2,_ delta:Vec2,_ tint:Int=0xffeda8) {
            let ship=root.disc(23,tint,at:start)
            ship.yScale=0.35
            ship.zRotation=atan2(delta.y,delta.x)
            ship.disc(9,0x823339,z:2)
            _=ship.halo(radius:62,color:0xffbf48)
            ship.run(.sequence([.wait(forDuration:0.36),.moveBy(x:delta.x,y:delta.y,duration:1.9)]))
        }
        func wheel(_ r:Double) {
            let rim=root.ring(r,0xfcc872,4)
            rim.position=p.cg
            for i in 0..<10 {
                let a=Double(i)*Double.pi/5
                rim.disc(9,0xfff6cb,at:Vec2(x:r*cos(a),y:r*sin(a)))
            }
            rim.run(.rotate(byAngle:.pi/4,duration:1.6))
        }
        switch city.number {
        case 1: lamps(9,p+Vec2(x:-42,y:41),Vec2(x:4,y:-19))
        case 2: lamps(7,p-Vec2(x:8,y:70),Vec2(x:1,y:21))
        case 3: boat(p-Vec2(x:168,y:120),Vec2(x:228,y:26))
        case 4: lamps(10,p+Vec2(x:-109,y:-62),Vec2(x:23,y:11))
        case 5: boat(p-Vec2(x:172,y:80),Vec2(x:96,y:183),0xe2452f)
        case 6: lamps(14,p-Vec2(x:180,y:93),Vec2(x:28,y:8))
        case 7: lamps(8,p-Vec2(x:84,y:57),Vec2(x:24,y:0));boat(p-Vec2(x:142,y:125),Vec2(x:264,y:-20))
        case 8: boat(p-Vec2(x:28,y:156),Vec2(x:76,y:230),0x4d9675)
        case 9: wheel(21)
        case 10: lamps(16,p-Vec2(x:161,y:40),Vec2(x:19,y:-16))
        case 11: wheel(43)
        case 12: for i in 0...4 {boat(p-Vec2(x:151+Double(i)*48,y:85),Vec2(x:312,y:0))}
        case 13: lamps(8,p-Vec2(x:90,y:144),Vec2(x:25,y:3),0xff7433)
        case 14: wheel(31);lamps(4,p-Vec2(x:32,y:46),Vec2(x:20,y:0))
        case 15: wheel(77)
        case 16: lamps(10,p+Vec2(x:20,y:28),Vec2(x:-15,y:-26))
        case 17: boat(p-Vec2(x:100,y:10),Vec2(x:166,y:15))
        case 18: lamps(10,p-Vec2(x:104,y:101),Vec2(x:23,y:-6))
        case 19: boat(p-Vec2(x:119,y:115),Vec2(x:210,y:75),0x162634);boat(p+Vec2(x:105,y:-20),Vec2(x:-203,y:-46),0x2c2242)
        case 20: wheel(52);wheel(79)
        case 21: lamps(8,p-Vec2(x:80,y:82),Vec2(x:23,y:-13),0x96e4ff)
        case 22: boat(p-Vec2(x:96,y:150),Vec2(x:200,y:168),0xffc635)
        case 23: boat(p+Vec2(x:80,y:-106),Vec2(x:66,y:192))
        case 24: lamps(6,p-Vec2(x:80,y:119),Vec2(x:31,y:3))
        case 25: lamps(12,p-Vec2(x:135,y:128),Vec2(x:25,y:3),0xff7538)
        case 26: for i in 0...4 {boat(p-Vec2(x:130,y:120+Double(i)*19),Vec2(x:174,y:-147),0xc5f4ba)}
        case 27: lamps(10,p-Vec2(x:91,y:186),Vec2(x:19,y:12))
        case 28: boat(p-Vec2(x:130,y:93),Vec2(x:204,y:134));boat(p+Vec2(x:70,y:55),Vec2(x:-205,y:-133))
        case 29: lamps(11,p,Vec2(x:3,y:-20));boat(p-Vec2(x:164,y:154),Vec2(x:174,y:-54))
        default:
            for side in [-1.0,1.0] {lamps(15,p+Vec2(x:side*272,y:116),Vec2(x:-side*18,y:-10))}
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
