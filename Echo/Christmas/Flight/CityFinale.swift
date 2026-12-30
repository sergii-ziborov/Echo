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
        // Match the live traffic layer so the bridge occludes passing boats.
        let trafficZ = -11 - root.zPosition
        func wet(_ q: Vec2) -> Bool { plan.water.contains(q.cg, using: .evenOdd) }

        func reflection(near point: Vec2, color: Int) {
            let lights = wet(point) ? [point] : plan.lamps.compactMap(\.reflection) + plan.reflections
            guard let anchor = lights.min(by: { $0.distance(to: point) < $1.distance(to: point) }),
                  anchor.distance(to: point) < 380, wet(anchor) else { return }
            for i in 0..<8 {
                let q = anchor + Vec2(x: 3 * sin(Double(i) * 2.6), y: -Double(i) * 6)
                // A quay or an island can interrupt the reflection.
                guard wet(q) else { break }
                var half = 17 - Double(i)
                while half >= 4 && (!wet(q - Vec2(x: half, y: 0)) || !wet(q + Vec2(x: half, y: 0))) {
                    half -= 3
                }
                guard half >= 4 else { continue }
                let glint = root.halo(radius: 1, color: color, at: q, z: trafficZ - 1)
                glint.size = CGSize(width: half * 2, height: 6)
                glint.alpha = 0
                glint.run(.sequence([.wait(forDuration: start + 0.055 * Double(i)),
                                     .fadeAlpha(to: 0.88, duration: 0.17),
                                     .group([.scaleX(to: 0.47, duration: 1.5), .fadeAlpha(to: 0.24, duration: 1.5)])]))
            }
        }

        // Use short windows of the exact same splines as the live town.
        // Reconnecting even two valid points with a chord can cut across a bank.
        func parade(_ kind: TownMiniature.Kind, _ color: Int, count: Int = 1) {
            let boat = kind == .ferry || kind == .gondola
            let walking = kind == .walker || kind == .cat || kind == .skater
            let width = boat ? 26.0 : walking ? 23.0 : 32.0
            let spacing = width * (kind == .coach ? 0.83 : 1.4)
            let reach = (walking ? 98.0 : 178.0) + Double(count - 1) * spacing
            let routes = boat ? plan.boatTrips : walking ? plan.footpaths + plan.trips : plan.trips
            var best: (points: [Vec2], offset: Double, cost: Double)?
            for route in routes where route.count > 1 {
                var length = 0.0, closest = Double.infinity, offset = 0.0
                var last = route[0]
                for q in route {
                    length += last.distance(to: q)
                    last = q
                    let d = q.distance(to: p)
                    if d < closest { closest = d; offset = length }
                }
                let cost = closest + max(0, reach - length)
                guard length >= 50, cost < (best?.cost ?? .infinity) else { continue }
                best = (route, offset, cost)
            }
            guard let best, let track = TownTrack(best.points) else { return }
            let span = min(reach, track.length)
            let lower = min(track.length - span, max(0, best.offset - span / 2))
            let number = min(count, 1 + Int((span - 46) / spacing))
            let travel = span - Double(number - 1) * spacing
            let samples = Int(ceil(span / 6))
            let path = CGMutablePath()
            for i in 0...samples {
                let q = track.pose(at: (lower + span * Double(i) / Double(samples)) / track.length).point
                guard wet(q) == boat else { return }
                if i == 0 { path.move(to: q.cg) } else { path.addLine(to: q.cg) }
            }
            if kind == .cabin {
                let cable = SKShapeNode(path: path)
                cable.strokeColor = UIColor(winter: 0xffdaa5)
                cable.lineWidth = 2.4
                cable.zPosition = trafficZ - 1
                cable.alpha = 0
                root.addChild(cable)
                cable.run(.sequence([.wait(forDuration: start), .fadeAlpha(to: 0.75, duration: 0.17)]))
            }
            for i in 0..<number {
                let carrier = SKNode()
                carrier.zPosition = trafficZ
                carrier.alpha = 0
                root.addChild(carrier)
                let halo = carrier.halo(radius: width * 0.68, color: color, at: Vec2(x: width * 0.22, y: 0), z: -1)
                halo.alpha = 0.80
                let actor = TownMiniature.make(kind, width: width)
                carrier.addChild(actor)
                let offset = lower + Double(i) * spacing
                let initial = track.pose(at: offset / track.length)
                carrier.position = initial.point.cg
                carrier.zRotation = initial.heading
                let duration = 1.86
                let move = SKAction.customAction(withDuration: duration) { node, elapsed in
                    let progress = (offset + travel * Double(elapsed) / duration) / track.length
                    let pose = track.pose(at: progress)
                    node.position = pose.point.cg
                    node.zRotation = pose.heading
                }
                move.timingMode = .easeInEaseOut
                carrier.run(.sequence([.wait(forDuration: start), .group([move, .fadeIn(withDuration: 0.15)])]))
                if walking {
                    actor.run(.repeat(.sequence([.moveBy(x: 0, y: 1, duration: 0.13),
                                                 .moveBy(x: 0, y: -1, duration: 0.13)]), count: 9))
                }
            }
        }
        func ferrisWheel() {
            // The Prater wheel stands on a separate site, clear of the spires.
            let target = p + Vec2(x: 190, y: -104)
            let sites = plan.trips.joined().filter { q in
                q.distance(to: p) > 172 && q.distance(to: target) < 165 &&
                city.houses.allSatisfy { q.distance(to: $0.position) > 129 }
            }.sorted { $0.distance(to: target) < $1.distance(to: target) }
            guard let center = sites.first(where: { plan.shore.dry($0, radius: 54) }) else { return }
            let base = SKNode()
            base.position = center.cg
            base.zPosition = 9
            base.alpha = 0
            root.addChild(base)
            let legs = CGMutablePath()
            legs.move(to: CGPoint(x: -22, y: -47))
            legs.addLine(to: .zero)
            legs.addLine(to: CGPoint(x: 22, y: -47))
            let stand = SKShapeNode(path: legs)
            stand.strokeColor = UIColor(winter: 0xa97248)
            stand.lineWidth = 5
            base.addChild(stand)
            let wheel = SKNode()
            base.addChild(wheel)
            let spokes = CGMutablePath()
            for i in 0..<10 {
                let a = Double(i) * .pi / 5
                let q = Vec2(x: 38 * cos(a), y: 38 * sin(a))
                spokes.move(to: .zero)
                spokes.addLine(to: q.cg)
                let lamp = wheel.halo(radius: 13, color: i.isMultiple(of: 2) ? honey : accent, at: q, z: 2)
                lamp.disc(4.5, 0xffefb1, z: 1)
            }
            let frame = SKShapeNode(path: spokes)
            frame.strokeColor = UIColor(winter: 0xffdb94, 0.80)
            frame.lineWidth = 1.6
            wheel.addChild(frame)
            wheel.disc(5, 0xffcd76, z: 3)
            base.run(.sequence([.wait(forDuration: start), .fadeIn(withDuration: 0.20)]))
            wheel.run(.sequence([.wait(forDuration: start), .rotate(byAngle: .pi / 5, duration: 1.64)]))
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
            reflection(near: p, color: accent)
            parade(.skater, accent)
        case 2:
            lamps(7, p - Vec2(x: 8, y: 70), Vec2(x: 1, y: 21))
            parade(.walker, honey, count: 2)
        case 3:
            parade(.ferry, honey)
            reflection(near: p, color: honey)
        case 4:
            lamps(10, p + Vec2(x: -109, y: -62), Vec2(x: 23, y: 11))
            reflection(near: p, color: accent)
        case 5:
            parade(.cabin, 0xff8952)
        case 6:
            lamps(14, p - Vec2(x: 180, y: 93), Vec2(x: 28, y: 8))
            parade(.walker, accent)
        case 7:
            lamps(8, p - Vec2(x: 84, y: 57), Vec2(x: 24, y: 0))
            parade(.ferry, honey)
        case 8:
            parade(.ferry, 0x68f9b6)
            reflection(near: p, color: honey)
        case 9:
            bell()
        case 10:
            lamps(16, p - Vec2(x: 161, y: 40), Vec2(x: 19, y: -16))
            reflection(near: p, color: honey)
        case 11:
            if let bridge = plan.bridge {
                for side in [-1.0, 1.0] {
                    let span = bridge.waterline + Vec2(x: side * bridge.archOffset, y: 0)
                    lamps(3, span + Vec2(x: -12, y: 43), Vec2(x: 12, y: 0))
                    reflection(near: span, color: accent)
                }
            }
        case 12:
            parade(.coach, honey, count: 5)
        case 13:
            lamps(8, p - Vec2(x: 90, y: 144), Vec2(x: 25, y: 3), 0xff7433, paper: true)
            parade(.walker, accent)
        case 14:
            lamps(4, p - Vec2(x: 32, y: 46), Vec2(x: 20, y: 0))
        case 15:
            ferrisWheel()
        case 16:
            lamps(10, p + Vec2(x: 20, y: 28), Vec2(x: -15, y: -26))
            parade(.skater, honey)
        case 17:
            let glint = root.halo(radius: 58, color: honey, at: p - Vec2(x: 100, y: 10), z: 9)
            glint.alpha = 0
            glint.xScale = 0.52
            glint.run(.sequence([.wait(forDuration: start), .fadeIn(withDuration: 0.18),
                                 .moveBy(x: 187, y: 15, duration: 1.30), .fadeOut(withDuration: 0.24)]))
            lamps(5, p - Vec2(x: 52, y: 31), Vec2(x: 27, y: 3))
        case 18:
            lamps(10, p - Vec2(x: 104, y: 101), Vec2(x: 23, y: -6))
            reflection(near: p, color: honey)
        case 19:
            parade(.gondola, honey, count: 2)
        case 20:
            for row in 0...1 {
                lamps(7, p + Vec2(x: -66, y: -44 + Double(row) * 24), Vec2(x: 22, y: 0))
            }
        case 21:
            lamps(8, p - Vec2(x: 80, y: 82), Vec2(x: 23, y: -13), 0x96e4ff)
            parade(.walker, accent)
        case 22:
            parade(.tram, 0xffc635)
        case 23:
            parade(.ferry, accent)
            reflection(near: p, color: honey)
        case 24:
            lamps(6, p - Vec2(x: 80, y: 119), Vec2(x: 31, y: 3))
            parade(.cat, honey)
        case 25:
            lamps(12, p - Vec2(x: 135, y: 128), Vec2(x: 25, y: 3), 0xff7538, paper: true)
        case 26:
            parade(.walker, 0xc5f4ba, count: 5)
        case 27:
            lamps(10, p - Vec2(x: 91, y: 186), Vec2(x: 19, y: 12))
            parade(.ferry, accent)
        case 28:
            parade(.cabin, 0x98d6ff, count: 2)
        case 29:
            lamps(11, p, Vec2(x: 3, y: -20))
            reflection(near: p, color: honey)
            parade(.ferry, honey)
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
        let night = args.contains("-nightFlight") && (args.contains("-fly") || args.contains("-freeze"))
        guard sheet || night || (args.firstIndex(of:"-santa").map { args.indices.contains($0+1) && args[$0+1]==city.id } ?? false) else { return nil }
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
        // A deliberate near miss and a return across the first echo.
        // This recording uses normal steering, pickups and collision checks.
        if args.contains("-treatsDemo"), city.id == "vie" {
            goals[3].x -= 45
            goals[3].y += 92
            goals.insert(goals[3], at: 4)
            goals.insert(goals[0], at: 5)
        }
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
