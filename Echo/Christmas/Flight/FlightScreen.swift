import SwiftUI
import SpriteKit

struct FlightScreen:View {
    let request:FlightRequest
    let book:FlightBook
    let onLeave:(Int?)->Void
    let onNext:(FlightRequest)->Void
    @Environment(\.scenePhase) private var appPhase
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var scene:FlightScene
    @State private var count=0
    @State private var guiding = true
    @State private var teaching = false
    @AppStorage("santa.tutorial.sleighDelivery") private var learnedDelivery = false
    @AppStorage("santa.tutorial.echoClocks") private var learnedEchoClocks = false
    @State private var pouch = TreatPouch()
    @State private var notice: String?
    @State private var noticeTimer: Task<Void, Never>?
    @State private var paused=false
    @State private var crashed=false
    @State private var settings=false
    @State private var showingHelp=false
    @State private var confirmRestart=false
    @State private var next:FlightRequest?
    @State private var transition:Date?
    @State private var departed=false
    @State private var saving=false
    @State private var failed=false
    @State private var saved=false
    @State private var timer:Task<Void,Never>?
    @State private var live=false

    init(request:FlightRequest,book:FlightBook,onLeave:@escaping(Int?)->Void,onNext:@escaping(FlightRequest)->Void) {
        self.request=request;self.book=book;self.onLeave=onLeave;self.onNext=onNext
        _scene=State(initialValue:FlightScene(request:request,decoration:book.decoration))
    }
    private var duration: Double {
        if request.endless { return 3.2 }
        return reduce ? 0.8 : (request.replay ? 1.75 : 3.6)
    }
    private func text(_ en:String,_ ru:String)->String {book.text(en,ru)}
    var body:some View {
        GeometryReader { geo in
            let safe=geo.safeAreaInsets
            ZStack {
                FlightSurface(scene:scene,insets:UIEdgeInsets(top:safe.top+56,left:safe.leading,
                              bottom:safe.bottom+8,right:safe.trailing),reduced:reduce)
                    .ignoresSafeArea()
                if transition==nil { hud.accessibilityHidden(paused || crashed || failed) }
                if paused || crashed || failed { sheet }
                if let transition {
                    WatchTransition(started:transition,duration:duration,next:next?.city,
                                    russian:book.russian,reduce:reduce,final:request.city.number==30 && !request.endless,skip:advance)
                    if let next, next.endless {
                        VStack(spacing: 9) {
                            let promoted = City.nightLevel(at: next.visit) != City.nightLevel(at: request.visit)
                            if promoted {
                                Text(text("Level up!", "Новый уровень!"))
                                    .font(.system(.title2, design: .rounded, weight: .heavy))
                                    .foregroundStyle(Color.winterGold).shadow(color: .black, radius: 4)
                            }
                            NightGauge(depth: next.visit, score: next.gifts, russian: book.russian, promoted: promoted)
                                .reserveMedalSpace()
                            Spacer()
                            Button(text("Save & exit","Сохранить и выйти")) { leave(nil) }
                                .buttonStyle(StoryButtonStyle(secondary: true)).frame(maxWidth: 260)
                        }.padding(.vertical, 12)
                    }
                }
            }
        }
        .statusBarHidden()
        .onAppear {
            live=true
            #if DEBUG
            if CommandLine.arguments.contains("-pauseMenu") { paused = true; scene.halted = true }
            if CommandLine.arguments.contains("-flightTrace") {
                let path=URL.documentsDirectory.appendingPathComponent("flight-trace.txt")
                var log=(try? String(contentsOf:path,encoding:.utf8)) ?? ""
                log+="\(request.city.id) appeared tick=\(scene.world.tickIndex) gifts=\(scene.world.delivered.count)\n"
                try? log.write(to:path,atomically:true,encoding:.utf8)
            }
            #endif
            scene.onEvent=receive
            let beginner = request.city.number == 1 && !request.replay && !request.endless && book.completed == 0
            teaching = beginner && (!learnedDelivery || preview)
            scene.showGesture = teaching
            scene.onTakeoff = {
                withAnimation(reduce ? nil : .easeOut(duration: 0.18)) { guiding = false }
            }
            // Returning players learned the old one-clock rule. Show the new tip in any city.
            let needsEchoTip = preview ? beginner : !learnedEchoClocks
            if needsEchoTip {
                scene.onFirstEcho = {
                    guard live, !departed else { return }
                    if !preview { learnedEchoClocks = true }
                    announce(text("Santa and the lead deer must each dodge their own copy",
                                  "Вожаку опасен другой вожак, Санте — другой Санта"), duration: 3.2)
                }
            }
            scene.onPause={ togglePause() }
            scene.onRetry={ retry() }
            scene.onRewind={ rewind() }
        }
        #if DEBUG
        .task(id:request.id) {
            if CommandLine.arguments.contains("-watchPlates") {
                await TownPainting.exportWatchPlates()
                return
            }
            guard let pilot=scene.demo,pilot.sheet else{return}
            for _ in 0..<180 where scene.world.tickIndex < (pilot.haltTick ?? 0) {
                try? await Task.sleep(for:.milliseconds(70))
            }
            try? await Task.sleep(for:.seconds(1.1))
            guard !Task.isCancelled,let view=scene.view,
                  let frame=view.texture(from:scene,crop:CGRect(origin:.zero,size:scene.size)) else{return}
            let prefix = pilot.haltTick == 0 ? "before-" : String(format:"%02d-",request.city.number)
            let url=URL.documentsDirectory.appendingPathComponent(prefix+request.city.id+".jpg")
            try? UIImage(cgImage:frame.cgImage()).jpegData(compressionQuality:0.9)?.write(to:url,options:.atomic)
            if request.city.number<30 {onNext(FlightRequest(city:City.all[request.city.number]))}
        }
        #endif
        .onDisappear {
            live=false
            timer?.cancel()
            noticeTimer?.cancel()
            scene.detach()
            scene.onTakeoff=nil
            scene.onFirstEcho=nil
            scene.onEvent=nil;scene.onPause=nil;scene.onRetry=nil;scene.onRewind=nil
        }
        .onChange(of:appPhase) {
            if appPhase != .active && scene.world.phase == .playing && scene.world.hasStarted {
                paused=true;scene.halted=true
            } else if appPhase == .active,let transition,Date().timeIntervalSince(transition)>=duration {advance()}
        }
        .fullScreenCover(isPresented:$settings,onDismiss:{
            if !request.endless && book.relaxed != request.relaxed {confirmRestart=true}
        }) { SettingsView(book:book) }
        .fullScreenCover(isPresented:$showingHelp){ FlightLesson(book:book) }
        .confirmationDialog(text("Start over with the new rules?", "Начать заново с новыми правилами?"),isPresented:$confirmRestart,titleVisibility:.visible) {
            Button(text("Start over","Заново"),role:.destructive){retry()}
            Button(text("Keep this flight","Продолжить полёт"),role:.cancel){}
        }
    }

    private var hud: some View {
        VStack {
            HStack {
                HStack(spacing: 5) {
                    StoryArt("parcel").frame(width: 34, height: 34)
                        .shadow(color: .black.opacity(0.32), radius: 2, y: 2)
                    Text("\(count)/\(request.city.houses.count)")
                        .monospacedDigit().contentTransition(.numericText(value: Double(count)))
                }
                .font(.system(.headline, design: .rounded, weight: .bold))
                .padding(.leading, 7).padding(.trailing, 14).frame(minHeight: 42)
                .background(LinearGradient.velvet, in: Capsule())
                .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.4))
                .shadow(color: .black.opacity(0.28), radius: 4, y: 3)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(text("Gifts delivered", "Подарков доставлено"))
                .accessibilityValue("\(count) / \(request.city.houses.count)")
                ForEach(FlightTreat.allCases, id: \.self) { kind in
                    if pouch[kind] == .held {
                        StoryArt(kind.rawValue)
                            .frame(width: 29, height: 29).padding(4)
                            .background(LinearGradient.velvet, in: Circle())
                            .overlay(Circle().strokeBorder(LinearGradient.brass, lineWidth: 1))
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(benefit(kind))
                            .transition(reduce ? .opacity : .scale.combined(with: .opacity))
                    }
                }
                Spacer(minLength: 2)
                Button(action: togglePause) { StoryCoin(symbol: "pause.fill", size: 46) }
                    .buttonStyle(.plain).accessibilityLabel(text("Pause", "Пауза"))
            }.padding(.horizontal, 17).padding(.top, 6)
            if let tip = notice ?? firstTip {
                HStack(spacing: 8) {
                    if notice == nil {
                        if guiding {
                            Image(systemName: "hand.draw.fill").foregroundStyle(Color.winterGold).accessibilityHidden(true)
                        } else {
                            StoryArt("parcel").frame(width: 24, height: 24).accessibilityHidden(true)
                        }
                    }
                    Text(tip).fixedSize(horizontal: false, vertical: true)
                }
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(LinearGradient.velvet, in: Capsule())
                    .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1))
                    .frame(maxWidth: 410)
                    .reserveMedalSpace()
                    .padding(.horizontal, 12)
                    .allowsHitTesting(false)
            }
            Spacer()
            if request.endless {
                NightGauge(depth: request.visit, score: request.gifts + count, russian: book.russian)
                    .padding(.bottom, 7).allowsHitTesting(false)
            }
        }.foregroundStyle(Color.winterCream)
    }

    private var preview: Bool {
        #if DEBUG
        return ShellPreview.requested
        #else
        return false
        #endif
    }

    private var firstTip: String? {
        guard teaching, count == 0 else { return nil }
        return guiding
            ? text("Drag the reindeer in the golden ring", "Потяни за оленя в золотом круге")
            : text("Fly the sleigh over a roof to drop a gift", "Проведи сани над крышей, и Санта бросит подарок")
    }

    private func benefit(_ kind: FlightTreat) -> String {
        switch kind {
        case .milk: text("Milk blocks one collision", "Молоко защитит от одного удара")
        case .gingerbread: text("Gingerbread catches one near miss", "Пряник поможет, если чуть промахнёшься")
        }
    }

    private func announce(_ message: String, duration: Double = 2.1) {
        noticeTimer?.cancel()
        withAnimation(reduce ? nil : .easeOut(duration: 0.15)) { notice = message }
        noticeTimer = Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            withAnimation(reduce ? nil : .easeOut(duration: 0.22)) { notice = nil }
        }
    }

    private var sheet: some View {
        ZStack {
            Color.polarNight.opacity(0.49).ignoresSafeArea()
            ViewThatFits(in: .vertical) {
                flightPanel.fixedSize(horizontal: false, vertical: true)
                ScrollView { flightPanel.padding(.vertical, 18) }
            }
        }
        .accessibilityAddTraits(.isModal)
    }

    private var flightPanel: some View {
        StoryPanel {
            VStack(spacing: 14) {
                HStack(spacing: 9) {
                    StoryStar(size: 11)
                    StoryStar(size: 19)
                    StoryArt(failed ? "parcel" : paused ? String(format: "city%02da", request.city.number)
                             : collisionArt)
                        .frame(width: 78, height: 67)
                        .shadow(color: .black.opacity(0.28), radius: 4, y: 4)
                    StoryStar(size: 19)
                    StoryStar(size: 11)
                }
                Text(failed ? text("Couldn’t save this flight", "Не удалось сохранить полёт")
                     : paused ? book.name(request.city) : reason)
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if failed {
                    Button(text("Save again", "Повторить сохранение")) { finish() }
                        .buttonStyle(StoryButtonStyle())
                } else {
                    if request.endless {
                        NightGauge(depth: request.visit, score: request.gifts + count, russian: book.russian)
                        if crashed {
                            Text(text("Best night", "Лучшая ночь") + " · \(book.endlessBest)")
                                .font(.system(.subheadline, design: .rounded, weight: .bold))
                                .foregroundStyle(Color.winterGold)
                        }
                    }
                    if paused {
                        Button(action: togglePause) {
                            Label(text("Resume", "Продолжить"), systemImage: "play.fill")
                        }.buttonStyle(StoryButtonStyle())
                    } else if crashed && scene.world.canRewind {
                        Button(action: rewind) {
                            Label(text("Rewind", "Отмотать"), systemImage: "gobackward")
                        }.buttonStyle(StoryButtonStyle())
                    }
                    Button(action: retry) {
                        Label(text("Retry", "Заново"), systemImage: "arrow.clockwise")
                    }.buttonStyle(StoryButtonStyle(secondary: paused || scene.world.canRewind))
                    if paused {
                        VStack(alignment: .leading, spacing: 7) {
                            Label(text("Drag the golden ring past a roof or hold your finger there until Santa flies over it.",
                                       "Веди оленя дальше за крышу или задержи на ней палец, пока Санта не сбросит подарок."),
                                  systemImage: "hand.draw.fill")
                            Label(text("Watch the clocks. Keep Santa clear of silver Santa and the lead deer clear of the silver leader.",
                                       "Следи за часами на копиях. Вожаку опасен только другой вожак, а Санте — другой Санта."),
                                  systemImage: "clock.fill")
                                .foregroundStyle(Color.winterCream)
                            if !request.city.airways.isEmpty {
                                Label(text("Keep the entire team clear of aircraft. Helicopters can circle back.",
                                           "Береги всю упряжку от самолётов и вертолётов. Вертолёт может вернуться по кругу."),
                                      systemImage: "airplane")
                            }
                            ForEach(scene.world.treatSpots, id: \.kind) { spot in
                                HStack(spacing: 7) {
                                    StoryArt(spot.kind.rawValue).frame(width: 24, height: 24)
                                    Text(benefit(spot.kind))
                                }
                            }
                        }
                        .font(.system(.footnote, design: .rounded, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if paused || (crashed && scene.world.cause == .past) {
                        Button(text("How copies fly", "Как летят копии")) { showingHelp = true }
                            .font(.system(.callout, design: .rounded, weight: .bold))
                            .foregroundStyle(Color.winterGold).frame(minHeight: 44)
                    }
                    HStack(alignment: .top, spacing: 4) {
                        panelLink("map.fill", text("Map", "К карте")) { leave(request.city.number) }
                        if paused { panelLink("gearshape.fill", text("Settings", "Настройки")) { settings = true } }
                        panelLink("house.fill", text("Home", "Домой")) { leave(nil) }
                    }.padding(.top, 5)
                }
            }
        }.frame(maxWidth: 354).padding(.horizontal, 16)
    }

    private func panelLink(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                StoryCoin(symbol: symbol, size: 44)
                Text(title).font(.system(.caption, design: .rounded, weight: .semibold))
                    .lineLimit(2).minimumScaleFactor(0.76).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }
    private var collisionArt: String {
        guard scene.world.cause == .aircraft else { return "past" }
        switch scene.world.airImpact?.kind {
        case .helicopter: return "heli"
        case .jet: return "jet"
        case .seaplane: return "float"
        default: return "plane"
        }
    }

    private var reason: String {
        guard scene.world.cause == .aircraft else {
            return scene.world.santaImpact != nil
                ? text("Santa met his past self", "Санта встретил свою копию")
                : text("The lead deer met its copy", "Вожак встретил свою копию")
        }
        return scene.world.airImpact?.kind == .helicopter
            ? text("A helicopter clipped the team", "Вертолёт задел упряжку")
            : text("An aircraft crossed your path", "На пути оказался самолёт")
    }
    private func togglePause(){
        guard live,!departed,!settings,!showingHelp,scene.world.phase == .playing else{return}
        paused.toggle()
        scene.halted=paused
    }
    private func receive(_ event:FlightEvent) {
        guard live,!departed else{return}
        switch event {
        case .delivery:
            book.recordDelivery(request, world: scene.world)
            if teaching {
                if !preview { learnedDelivery = true }
                teaching = false
                announce(text("The lights are on! Find the next roof", "Окна зажглись! Лети к следующей крыше"))
            }
            withAnimation(reduce ? nil : .spring(duration:0.23)) { count = scene.world.delivered.count }
        case .pickup(let kind):
            withAnimation(reduce ? nil : .spring(duration: 0.32)) { pouch = scene.world.treats }
            if request.city.number <= 3 { announce(benefit(kind)) }
        case .used(let kind):
            withAnimation(reduce ? nil : .easeOut(duration: 0.16)) { pouch = scene.world.treats }
            if kind == .milk, scene.world.airImpact?.kind == .helicopter {
                announce(text("The shield blocked the helicopter!", "Щит спас от удара вертолёта!"))
            } else {
                announce(kind == .milk ? text("Shield saved the team!", "Щит спас упряжку!")
                                      : text("Gingerbread delivered the gift!", "Пряник донёс подарок!"))
            }
        case .crash:
            if request.endless {finish()}
            timer=Task { @MainActor in
                try? await Task.sleep(for:.milliseconds(250))
                if !Task.isCancelled,live,scene.world.phase == .crashed {crashed=true}
            }
        case .won: finish()
        default:break
        }
    }
    private func finish() {
        guard live,!departed,!saved,!saving else{return}
        saving=true
        defer {saving=false}
        do {
            #if DEBUG
            if scene.demo != nil && !request.endless {
                if request.city.number<30 {next=FlightRequest(city:City.all[request.city.number])}
            } else {next=try book.finish(request,world:scene.world)}
            #else
            next=try book.finish(request,world:scene.world)
            #endif
            failed=false
            saved=true
        } catch {failed=true;return}
        guard scene.world.phase == .won else {return}
        transition=Date()
        let delay=duration
        timer=Task { @MainActor in
            try? await Task.sleep(for:.seconds(delay*0.41))
            guard !Task.isCancelled,live else{return}
            WinterSound.shared.play(.windup)
            try? await Task.sleep(for:.seconds(delay*0.59))
            // The scene callback may have been installed while the app was
            // inactive at cold launch. The saved destination is always safe
            // to present. Background recovery and Skip use the same gate.
            if !Task.isCancelled {advance()}
        }
    }
    private func rewind(){
        guard live,!departed,!failed,scene.rewind() else{return}
        noticeTimer?.cancel()
        notice = nil
        pouch = scene.world.treats
        timer?.cancel();crashed=false;count=scene.world.delivered.count
    }
    private func retry() {
        guard live,!departed,!failed,transition==nil,!settings else{return}
        do {
            let other=request.endless ? try book.startEndless() : request.retry(relaxed:book.relaxed)
            onNext(other)
        } catch {book.writeFailed=true}
    }
    private func leave(_ number:Int?) {
        guard live,!departed else{return}
        if transition != nil { timer?.cancel() }
        onLeave(number)
    }
    private func advance() {
        guard live,!departed,transition != nil,saved else{return}
        departed=true;timer?.cancel()
        if let next {onNext(next)} else {onLeave(request.city.number)}
    }
}

private struct FlightLesson:View {
    let book:FlightBook
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var preview = EchoLessonScene()
    var body:some View {
        ViewThatFits(in: .vertical) {
            lesson.fixedSize(horizontal: false, vertical: true)
            ScrollView { lesson }
        }
        .foregroundStyle(Color.winterCream)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { StoryLandscape() }
    }

    private var lesson: some View {
        VStack(spacing:28) {
            Text(book.text("Those sleighs follow your earlier path.","Эти сани повторяют твой путь")).font(.title2.bold()).multilineTextAlignment(.center)
            SpriteView(scene: preview, preferredFramesPerSecond: 30, options: [.allowsTransparency])
                .frame(height: 240)
                .onChange(of: reduced, initial: true) { _, value in preview.reduced = value }
                .allowsHitTesting(false)
            Text(book.text("The clocks mark Santa and the lead deer. Each can only collide with their own copy. You can fly through the four pairs of reindeer in between.",
                           "Часы отмечают Санту и вожака. Каждый может столкнуться только со своей копией. Над четырьмя парами оленей между ними можно пролететь."))
                .font(.system(.headline, design: .rounded)).multilineTextAlignment(.center)
            Button(book.text("Done","Готово")){dismiss()}.buttonStyle(StoryButtonStyle())
        }.padding(28).frame(maxWidth: 510)
    }
}

/// Use the same two clocks as the replay in a real flight.
@MainActor
private final class EchoLessonScene: SKScene {
    var reduced = false
    private let player = SleighTeam()
    private let echo = SleighTeam(ghost: true)
    private var lead = FlightHarness(departure: 0)
    private var past = FlightHarness(departure: 0, scale: FlightHarness.echoScale)
    private var start: TimeInterval?
    private let route: [Vec2] = (0...360).map { tick in
        let t = Double(tick) / 360.0
        let lift = sin(Double.pi * t)
        return Vec2(x: 346 + t * 598, y: 174 + 364 * lift * lift)
    }

    override init() {
        super.init(size: CGSize(width: 1000, height: 720))
        scaleMode = .aspectFit
        backgroundColor = .clear
        let path = CGMutablePath()
        path.addLines(between: route.map(\.cg))
        let trail = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [14, 13]))
        trail.strokeColor = UIColor(winter: 0xffda79, 0.75)
        trail.lineWidth = 5
        addChild(trail)
        echo.root.echoClock(radius: 34).position = CGPoint(x: -10, y: 59)
        echo.shell.echoClock(radius: 34, santa: true).position = CGPoint(x: -24, y: 68)
        addChild(echo.root)
        addChild(player.root)
        player.cargo?.update(delivered: 0, total: 5, animated: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func update(_ currentTime: TimeInterval) {
        if start == nil { start = currentTime }
        let tick = reduced ? 247 : Int((currentTime - (start ?? currentTime)) * 60) % 512
        let now = min(360, tick)
        let then = min(360, max(0, tick - 126))
        lead.follow(route, through: now)
        past.follow(route, through: then)
        player.root.position = route[now].cg
        echo.root.position = route[then].cg
        player.root.alpha = max(0, min(1, Double(390 - tick) / 30))
        echo.root.alpha = min(1, Double(then) / 20, Double(512 - tick) / 26)
        player.pose(lead, reduced: reduced)
        echo.pose(past, reduced: reduced)
    }
}
