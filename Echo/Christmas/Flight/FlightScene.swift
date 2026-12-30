import SpriteKit
import SwiftUI

@MainActor
final class FlightScene: SKScene {
    let world:FlightWorld
    let request:FlightRequest
    var reduce=false {
        didSet {
            guard oldValue != reduce, loaded else { return }
            life?.removeFromParent()
            life = LivingTown.install(city: world.city, on: map, reduced: reduce)
            for child in map.children where child is SKEmitterNode {
                child.isHidden = reduce
            }
        }
    }
    private var life: SKNode?
    var onEvent: ((FlightEvent)->Void)?
    var onTakeoff:(()->Void)?
    var onFirstEcho: (() -> Void)?
    var showGesture = false
    var onPause:(()->Void)?
    var onRetry:(()->Void)?
    var onRewind:(()->Void)?
    var halted=false { didSet { clearInput(); sky.isPaused=halted } }
    private var sky=SKNode()
    private let effects=SKNode()
    private let seam=SKNode()
    private let countdown=SKShapeNode()
    private let frost=SKNode()
    private let star=SKNode()
    private var treats = [(spot: TreatSpot, node: SKNode)]()
    private let pointer=SKNode()
    private let spark=SKNode()
    private var sleds=[Sleigh]()
    private var roofs=[ChristmasRoof]()
    private var traffic=[AirModel]()
    private var last:TimeInterval?
    private var readyTime=0.0
    private var projection=FlightProjection(.zero,insets:.zero)
    private var insets=UIEdgeInsets.zero
    private weak var contact:UITouch?
    private var target:Vec2?
    private var remote:Vec2?
    private var attached=false
    private var loaded=false
    private var decoration=0
    private var warnings=Set<Int>()
    private let link=FlightPhoneLink.shared
    #if DEBUG
    let demo:FlightDemo?
    private let teamCamera = CommandLine.arguments.contains("-teamCamera")
    #endif
    init(request:FlightRequest, decoration:Int) {
        self.request=request
        self.decoration=decoration
        world=FlightWorld(city:request.city,relaxed:request.relaxed,endless:request.endless)
        #if DEBUG
        demo=FlightDemo(request.city)
        #endif
        super.init(size:CGSize(width:390,height:840))
        anchorPoint = .zero
        scaleMode = .resizeFill
        backgroundColor=UIColor(winter:0x0d233d)
    }
    required init?(coder:NSCoder) {nil}
    override func didMove(to view:SKView) {
        super.didMove(to:view)
        if !loaded { build(); loaded=true }
        configure(view.bounds.size, insets:insets)
        attached=true
        link.visitIndex=request.visit
        link.replay=request.replay
        link.endless=request.endless
        link.attach(owner:self,steer:{[weak self] vector in self?.remote=vector },
                    pause:{ [weak self] in self?.onPause?() },retry:{[weak self] in self?.onRetry?()},
                    rewind:{[weak self] in self?.onRewind?()})
        WinterSound.shared.enter(world.city)
    }
    override func willMove(from view:SKView) { detach() }
    func detach() {
        attached=false
        clearInput()
        link.detach(owner:self)
    }
    func configure(_ viewport:CGSize,insets:UIEdgeInsets) {
        guard viewport.width>0,viewport.height>0 else{return}
        self.insets=insets
        if size != viewport {size=viewport}
        let next=FlightProjection(viewport,insets:insets)
        if next != projection {clearInput()}
        projection=next
        sky.position=CGPoint(x:projection.frame.midX,y:size.height-projection.frame.midY)
        sky.setScale(projection.frame.width/1000)
    }
    private let map=SKNode()
    private func build() {
        let city=world.city
        addChild(sky)
        sky.addChild(map)
        map.position=CGPoint(x:-500,y:-750)
        let ground=SKSpriteNode(texture:SKTexture(image:TownPainting.render(city, separateBridge: true)))
        ground.size=TownPainting.size
        ground.zPosition = -20
        ground.position=CGPoint(x:500,y:750)
        map.addChild(ground)
        for side in [-1.0,1.0] {
            let bank=SKSpriteNode(texture:ground.texture)
            bank.size=ground.size
            bank.xScale = -1
            bank.position=CGPoint(x:500+side*ground.size.width,y:750)
            bank.zPosition = -21
            bank.color=UIColor(winter:0x0d233d)
            bank.colorBlendFactor=0.48
            map.addChild(bank)
        }
        life = LivingTown.install(city: city, on: map, reduced: reduce)
        TownPainting.installBridges(city, on: map)
        for h in city.houses {
            let roof=ChristmasRoof(city,h)
            roofs.append(roof)
            map.addChild(roof.root)
        }
        seam.position=city.arrival.cg
        seam.zPosition=17
        map.addChild(seam)
        _=seam.halo(radius:96,color:0xf5aa32)
        _=seam.ring(54,0x663c24,9)
        _=seam.ring(54,0xf8d582,5,z:1)
        for j in 0..<12 {
            let angle=Double(j)*Double.pi/6
            seam.disc(3,0xffdf96,at:Vec2(x:43*cos(angle),y:43*sin(angle)),z:2)
        }
        seam.addChild(countdown)
        countdown.lineWidth=8
        countdown.lineCap = .round
        countdown.strokeColor=UIColor(winter:0xffffff)
        countdown.zPosition=3
        seam.addChild(frost)
        _=frost.halo(radius:108,color:0xb5e7ff,z:4)
        frost.art("past",72,z:5)
        for i in 0..<8 {
            let a = Double(i) * .pi / 4
            let ice = SnowLight.point(0xd0fbff, size: i.isMultiple(of: 2) ? 27 : 17, flare: true)
            ice.position = CGPoint(x: cos(a) * 54, y: sin(a) * 54)
            ice.zPosition = 6
            frost.addChild(ice)
        }
        map.addChild(effects)
        effects.zPosition=30
        for i in 0...city.echoLimit {sleds.append(Sleigh(map,city:city,index:i,decoration:decoration))}
        for route in city.airways {let model=AirModel(route);traffic.append(model);map.addChild(model.root)}
        for spot in world.treatSpots {
            let item = SKNode()
            item.position = spot.position.cg
            item.zPosition = 29
            item.isHidden = true
            let milk = spot.kind == .milk
            let tint = milk ? 0x6beafb : 0xffb333
            _ = item.halo(radius: 88, color: tint, z: -2)
            let backing = item.halo(radius: 51, color: 0x182239, z: -1)
            backing.blendMode = .alpha
            item.art(spot.kind.rawValue, milk ? 88 : 92)
            for side in [-1.0, 1.0] {
                let twinkle = SnowLight.point(milk ? 0xd7ffff : 0xffefaa, size: side < 0 ? 19 : 13, flare: true)
                twinkle.position = CGPoint(x: side * 39, y: -side * 28)
                item.addChild(twinkle)
            }
            map.addChild(item)
            treats.append((spot, item))
        }
        if let point=city.starPosition {
            map.addChild(star)
            star.position=point.cg
            star.zPosition=29
            _=star.halo(radius:137,color:0xffd452)
            let path=CGMutablePath()
            for i in 0..<10 {
                let r=Double(i.isMultiple(of:2) ? 51 : 23)
                let a=Double(i)*Double.pi/5
                let p=CGPoint(x:r*sin(a),y:r*cos(a))
                if i==0 {path.move(to:p)} else {path.addLine(to:p)}
            }
            path.closeSubpath()
            let jewel=SKShapeNode(path:path)
            jewel.fillColor=UIColor(winter:0xffc022)
            jewel.strokeColor=UIColor(winter:0xfff7c5)
            jewel.lineWidth=5
            star.addChild(jewel)
            for i in 0..<6 {
                let gleam = SnowLight.point(i.isMultiple(of: 2) ? 0xffe396 : 0xfff7de,
                                            size: i.isMultiple(of: 2) ? 24 : 13, flare: true)
                gleam.zPosition = 2
                gleam.position = CGPoint(x: 27 + i * 11 + (i % 2) * 10, y: 40 + i * 15)
                gleam.alpha = 1 - Double(i) * 0.13
                star.addChild(gleam)
            }
            for i in 0..<3 {
                let a=Double(i)*2.094
                star.disc(5,0xfff9ce,at:Vec2(x:65*cos(a),y:65*sin(a)))
            }
        }
        if city.number==1 {
            let config=UIImage.SymbolConfiguration(pointSize:54,weight:.bold)
            if let symbol=UIImage(systemName:"hand.point.up.left.fill",withConfiguration:config) {
                let image=UIGraphicsImageRenderer(size:symbol.size).image { _ in
                    symbol.withTintColor(.white,renderingMode:.alwaysOriginal).draw(at:.zero)
                }
                let hint=SKSpriteNode(texture:SKTexture(image:image))
                hint.size=CGSize(width:74,height:83)
                pointer.addChild(hint)
            }
            pointer.zPosition=83
            map.addChild(pointer)
        }
        map.addChild(spark)
        spark.zPosition=31
        for close in [false,true] {
            let snow=SKEmitterNode()
            snow.particleTexture=SpritePaint.halo
            snow.particleColor = .white
            snow.particleColorBlendFactor=1
            snow.particlePositionRange=CGVector(dx:1780,dy:0)
            snow.position=CGPoint(x:500,y:2010)
            snow.zPosition=close ? 70 : 9
            snow.particleBirthRate=city.warm ? 1.3 : close ? 6 : 12
            snow.isHidden=reduce
            snow.particleLifetime=close ? 11 : 24
            snow.emissionAngle = -.pi/2+0.17
            snow.emissionAngleRange=0.38
            snow.particleSpeed=close ? 236 : 105
            snow.particleSpeedRange=36
            snow.particleScale=close ? 0.14 : 0.082
            snow.particleScaleRange=0.045
            snow.particleAlpha=close ? 0.67 : 0.84
            snow.particleSpeedRange=close ? 72 : 41
            snow.xAcceleration=close ? 5 : 1.3
            snow.particleAlphaRange=0.28
            snow.advanceSimulationTime(18)
            map.addChild(snow)
        }
        #if DEBUG
        if CommandLine.arguments.contains("-colliders") { showGeometry() }
        #endif
        sync(0)
    }

    func clearInput() {
        contact=nil
        target=nil
        remote=nil
        last=nil
        world.resetClock()
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?) {
        guard !halted, world.phase == .playing, contact==nil, let touch=touches.first, let view,
              let p=projection.point(touch.location(in:view),tracking:false) else { return }
        contact=touch; target=p
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?) {
        guard let touch=contact,touches.contains(touch),let view else {return}
        target=projection.point(touch.location(in:view),tracking:true)
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?) {
        if let touch=contact,touches.contains(touch) {contact=nil;target=nil}
    }
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?) {touchesEnded(touches,with:event)}

    override func update(_ currentTime:TimeInterval) {
        guard attached else {return}
        let dt=currentTime-(last ?? currentTime)
        last=currentTime
        link.tick(owner:self,world:world,paused:halted)
        #if DEBUG
        if let demo, demo.enabled {
            guard world.phase != .won else {return}
            demo.update(scene:self,dt:dt)
            sync(currentTime)
            return
        }
        #endif
        guard !halted, world.phase == .playing else {return}
        if !world.hasStarted {readyTime+=min(0.1,dt)}
        let steering = target ?? remote
        life?.isPaused = world.relaxed && world.hasStarted && steering == nil
        let events=world.step(dt:dt,target:steering)
        if world.needsPause {onPause?();return}
        handle(events)
        sync(currentTime)
    }

    func handle(_ events:[FlightEvent]) {
        var assisted = false
        for event in events {
            switch event {
            case .delivery(let i):
                let house=roofs[i]
                WinterSound.shared.play(.gift)
                // A frame may advance several ticks. Place the cargo on the
                // crossing pose before starting the parcel's arc.
                sleds[0].update(at: world.player, tick: world.tickIndex, index: 0,
                                world: world, clock: last ?? 0, reduced: reduce)
                let origin = sleds[0].giftOrigin(in: effects)
                let dst = house.house.position
                let distance = origin.distance(to: dst)
                let flight = reduce ? 0.18 : min(0.44, 0.23 + distance * 0.00056)
                let arrival = flight * 0.91
                house.set(true, animated: true, arrival: arrival)
                let parcel=effects.art("parcel",55,at:origin,z:42)
                if assisted && !reduce {
                    let courier = parcel.art("gingerbread", 73, at: Vec2(x: 0, y: 40), z: -0.5)
                    courier.run(.rotate(byAngle: -0.4, duration: flight))
                }
                assisted = false
                if !reduce {
                    SnowLight.burst(on: effects, at: house.house.position, tint: 0xffb633, radius: 95, delay: arrival)
                    let warmth = parcel.halo(radius: 58, color: 0xffb62a, z: -1)
                    warmth.alpha=0.68
                }
                let p=CGMutablePath()
                p.move(to:origin.cg)
                // Throw to the outside of the reins so the parcel stays
                // visible when sleigh and chimney line up vertically.
                let side = dst.x < origin.x ? 1.0 : -1.0
                let lift = min(122, 64 + distance * 0.2)
                let control = reduce ? origin.lerp(dst, 0.5) :
                    Vec2(x: origin.x + side * lift * 0.82, y: max(origin.y, dst.y) + lift)
                p.addQuadCurve(to: dst.cg, control: control.cg)
                let toss = SKAction.group([
                    .follow(p, asOffset: false, orientToPath: false, duration: flight),
                    .rotate(byAngle: reduce ? 0 : side * 0.76, duration: flight),
                    .sequence([.scale(to: reduce ? 1 : 1.18, duration: flight * 0.36),
                               .scale(to: 0.3, duration: flight * 0.64)])
                ])
                parcel.run(.sequence([toss, .removeFromParent()]))
                if world.delivered.count==roofs.count-1 && world.city.number<30 {
                    SKTexture(imageNamed:String(format:"city%02da",world.city.number+1)).preload {}
                }
            case .roof(let p):powder(at:p)
            case .pickup(let kind):
                WinterSound.shared.play(.glint, rate: kind == .milk ? 1.12 : 1.41)
                if !reduce, let spot = world.treatSpots.first(where: { $0.kind == kind }) {
                    let tint = kind == .milk ? 0x9fe9ff : 0xffbc55
                    let pick = effects.art(kind.rawValue, 88, at: spot.position, z: 38)
                    let pull = SKAction.move(to: world.player.cg, duration: 0.2)
                    pull.timingMode = .easeIn
                    pick.run(.sequence([.group([pull, .scale(to: 0.24, duration: 0.2),
                                                .rotate(byAngle: -0.45, duration: 0.2)]), .removeFromParent()]))
                    SnowLight.burst(on: effects, at: spot.position, tint: tint, radius: 115, count: 14, inward: true)
                }
            case .used(let kind):
                assisted = kind == .gingerbread
                WinterSound.shared.play(.glint, rate: kind == .milk ? 0.91 : 1.22)
                if !reduce {
                    let spot = kind == .milk ? world.impactPosition : world.player
                    SnowLight.burst(on: effects, at: spot,
                                    tint: kind == .milk ? 0x82edff : 0xffba40, radius: 153, count: 20)
                }
            case .star, .copy:
                WinterSound.shared.play(.glint,rate:event == .copy ? 0.82 : 1.3)
                if !reduce {
                    if event == .star {
                        SnowLight.burst(on: effects, at: world.player, tint: 0xffba38, radius: 164, count: 22)
                    } else {
                        SnowLight.burst(on: effects, at: world.city.arrival, tint: 0x90e7ff, radius: 110, count: 15)
                    }
                }
            case .crash:
                clearInput()
                WinterSound.shared.play(.landing)
                if !reduce {
                    sleds[0].shell.run(.sequence([.moveBy(x:0,y:26,duration:0.12),.moveBy(x:0,y:-26,duration:0.18),
                                                 .rotate(byAngle:0.34,duration:0.1)]))
                    let spot = world.impactPosition
                    if world.airImpact != nil {
                        SnowLight.burst(on: effects, at: spot, tint: 0xff994d, radius: 130, count: 16)
                    }
                    powder(at: spot)
                }
            case .won:
                clearInput()
                finale()
            }
            onEvent?(event)
        }
    }

    func rewind() -> Bool {
        guard world.rewind() else {return false}
        life?.isPaused = false
        clearInput()
        effects.removeAllChildren()
        for node in traffic { node.sounded=false }
        for roof in roofs {roof.set(world.delivered.contains(roof.house.id),animated:false)}
        sleds[0].shell.removeAllActions()
        sleds[0].shell.zRotation=0
        sleds[0].shell.position = .zero
        sync(last ?? 0)
        if !reduce {
            SnowLight.burst(on: effects, at: world.player, tint: 0xadeaff, radius: 164, count: 22, inward: true)
        }
        WinterSound.shared.play(.windup)
        return true
    }
    private func sync(_ clock:Double) {
        let tick=world.tickIndex
        // Leave a single, unambiguous control at takeoff. The clock belongs
        // to the launch site and becomes visible once the leader clears it.
        seam.isHidden = !world.hasStarted || (world.echoes.isEmpty && world.player.distance(to: world.city.arrival) < 90)
        if let delay=world.nextEchoIn {
            let path=CGMutablePath()
            let rot=2*Double.pi*delay/world.echoInterval
            path.addArc(center:.zero,radius:55,startAngle:.pi/2,endAngle:.pi/2+rot,clockwise:false)
            countdown.path=path
            countdown.isHidden=false
            frost.alpha=max(0,1-delay)
            frost.setScale(reduce ? 1 : 1 + min(1,delay) * 0.76)
            seam.alpha=0.93
        } else {seam.alpha=0.22;countdown.isHidden=true;frost.alpha=0}
        let echoes=world.interpolatedEchoes
        for (i,sled) in sleds.enumerated() {
            let p=i==0 ? world.interpolatedPlayer : (i<=echoes.count ? echoes[i-1] : .zero)
            sled.update(at:p,tick:tick-i*world.city.echoTicks,index:i,world:world,clock:clock,reduced:reduce)
        }
        for roof in roofs {roof.snow.isHidden=world.eaveHits[roof.house.id] != nil}
        for model in traffic {model.root.isHidden=true}
        for plane in world.aircraft { traffic[plane.id].show(plane,clock:clock) }
        for (spot, item) in treats {
            item.isHidden = world.delivered.count < spot.after || world.treats[spot.kind] != .available
            guard !item.isHidden else { continue }
            let angle = (world.hasStarted ? world.time : readyTime) * 3.25 + Double(spot.after)
            item.position.y = spot.position.y + (reduce ? 0 : 6 * sin(angle))
            item.zRotation = reduce ? 0 : 0.12 * cos(angle)
        }
        if let t=world.city.starTick,let p=world.city.starPosition {
            star.isHidden=world.star==nil && !(t-36...t).contains(tick)
            let delta=Double(max(0,t-tick))
            star.position=(p+Vec2(x:delta*3.2,y:delta*4.8)).cg
            star.setScale(1-delta/52)
            star.alpha=min(1,Double(t+241-tick)/30)
            star.zRotation=reduce ? 0 : 0.22*sin(clock*3.5)
        }
        if world.hasStarted, let takeoff = onTakeoff {
            onTakeoff = nil
            takeoff()
        }
        if !echoes.isEmpty, let warn = onFirstEcho {
            onFirstEcho = nil
            warn()
        }
        pointer.isHidden = !showGesture || world.hasStarted || contact != nil || readyTime < 0.6
        if !pointer.isHidden, let h = world.city.houses.first {
            let t = (readyTime - 0.6).truncatingRemainder(dividingBy: 3.35) / 3.35
            let u = min(1, max(0, (t - 0.23) / 0.58))
            let travel = reduce ? 0 : u * u * (3 - 2 * u)
            pointer.position = (world.city.arrival.lerp(h.position, travel) + Vec2(x: 34, y: -48)).cg
            pointer.alpha = reduce ? 0.85 : min(0.93, min(t, 1 - t) * 7)
            pointer.setScale(reduce ? 1 : 1 - 0.15 * sin(.pi * min(1, t / 0.33)))
        }
        #if DEBUG
        if let hit=map.childNode(withName:"hit") {hit.position=world.player.cg}
        if teamCamera, demo?.enabled == true {
            let focus = sleds[0].teamFocus
            let scale = size.width / 504
            sky.setScale(scale)
            sky.position = CGPoint(x: size.width / 2 - (focus.x - 500) * scale,
                                   y: size.height / 2 - (focus.y - 750) * scale)
        }
        #endif
    }
    private func powder(at p:Vec2) {
        WinterSound.shared.play(.powder)
        for i in 0..<(reduce ? 3 : 14) {
            let lump=effects.disc(i<3 ? 10 : 4,0xeaf7ff,at:p,z:34)
            let x=Double((i*13)%41-20)*2.1
            let path=CGMutablePath()
            path.move(to:p.cg)
            path.addQuadCurve(to:(p+Vec2(x:x,y:-76)).cg,control:(p+Vec2(x:x*0.8,y:23)).cg)
            lump.run(.sequence([.wait(forDuration:Double(i)*0.014),.follow(path,asOffset:false,orientToPath:false,duration:0.49),
                                .group([.scale(to:2,duration:0.23),.fadeOut(withDuration:0.22)]),.removeFromParent()]))
        }
    }
    private func finale() {
        let city=world.city
        let p=TownPainting.landmarkPosition(city)
        let focus=spark.halo(radius:city.number==1 ? 156 : 119,color:0xffb041,at:p,z:7)
        focus.alpha=0
        focus.run(.sequence([.wait(forDuration:0.38),.fadeIn(withDuration:0.27)]))
        spark.run(.sequence([.wait(forDuration:0.42),.run { MainActor.assumeIsolated { WinterSound.shared.play(.local) } }]))
        if reduce {return}
        sky.run(.sequence([.wait(forDuration:0.4),.scale(by:0.96,duration:0.6)]))
        CityFinale.animate(city,in:spark,center:p)
        SnowLight.burst(on: effects, at: p, tint: 0xffcd5e, radius: 206, delay: 0.45, count: 22)
        for sled in sleds where !sled.node.isHidden { sled.depart() }
        for child in map.children {if let snow=child as? SKEmitterNode {snow.yAcceleration=170}}
    }
    #if DEBUG
    private func showGeometry() {
        for house in roofs {
            let zone=map.ring(64,0xfadc55,3,z:100)
            zone.position=house.house.position.cg
        }
        for site in world.city.landmarks {
            let zone=map.ring(site.radius+24,0xfba198,3,z:100)
            zone.position=site.position.cg
        }
        let hit=map.ring(24,0x18f4af,3,z:101)
        hit.name="hit"
    }
    #endif
}

struct FlightSurface:UIViewRepresentable {
    let scene:FlightScene
    let insets:UIEdgeInsets
    let reduced:Bool
    func makeUIView(context:Context) -> SKView {
        let v=SKView()
        v.isMultipleTouchEnabled=true
        v.preferredFramesPerSecond=60
        v.ignoresSiblingOrder=false
        scene.reduce=reduced
        v.presentScene(scene)
        return v
    }
    func updateUIView(_ v:SKView,context:Context) {
        scene.reduce=reduced
        scene.configure(v.bounds.size,insets:insets)
    }
    func sizeThatFits(_ proposal:ProposedViewSize,uiView:SKView,context:Context) -> CGSize? {
        let s=proposal.replacingUnspecifiedDimensions()
        scene.configure(s,insets:insets)
        return s
    }
    static func dismantleUIView(_ v:SKView,coordinator:()) { v.presentScene(nil) }
}
