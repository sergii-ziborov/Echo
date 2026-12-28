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
    @AppStorage("santa.tutorial.encounters") private var encounters=0

    init(request:FlightRequest,book:FlightBook,onLeave:@escaping(Int?)->Void,onNext:@escaping(FlightRequest)->Void) {
        self.request=request;self.book=book;self.onLeave=onLeave;self.onNext=onNext
        _scene=State(initialValue:FlightScene(request:request,decoration:book.decoration))
    }
    private var duration:Double {reduce ? 0.8 : (request.replay || request.endless ? 1.75 : 3.6)}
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
                    if request.endless {
                        VStack {Spacer();Button(text("Save & exit","Сохранить и выйти")){leave(nil)}
                                .buttonStyle(StoryButtonStyle(secondary: true)).frame(maxWidth: 260).padding(.bottom, 12)}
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
            scene.detach()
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
                    if request.endless {
                        Text("∞ \(request.gifts+count)").foregroundStyle(Color.winterGold)
                    }
                }
                .font(.system(.headline, design: .rounded, weight: .bold))
                .padding(.leading, 7).padding(.trailing, 14).frame(minHeight: 42)
                .background(LinearGradient.velvet, in: Capsule())
                .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.4))
                .shadow(color: .black.opacity(0.28), radius: 4, y: 3)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(text("Gifts delivered", "Подарков доставлено"))
                .accessibilityValue("\(count) / \(request.city.houses.count)")
                Spacer()
                Button(action: togglePause) { StoryCoin(symbol: "pause.fill", size: 46) }
                    .buttonStyle(.plain).accessibilityLabel(text("Pause", "Пауза"))
            }.padding(.horizontal, 17).padding(.top, 6)
            Spacer()
        }.foregroundStyle(Color.winterCream)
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
                             : scene.world.cause == .aircraft ? "plane" : "past")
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
                    if request.endless && crashed {
                        Label(String(request.gifts + count), systemImage: "gift.fill").foregroundStyle(Color.winterGold)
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
                    if paused && request.city.number == 1 && encounters >= 2 {
                        Button(text("Follow the trail", "Как летят копии")) { showingHelp = true }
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
    private var reason:String {
        scene.world.cause == .aircraft ? text("An aircraft crossed your path","На пути оказался самолёт") :
            text("You met your past sleigh","Встреча со своими санями")
    }
    private func togglePause(){
        guard live,!departed,!settings,!showingHelp,scene.world.phase == .playing else{return}
        paused.toggle()
        scene.halted=paused
    }
    private func receive(_ event:FlightEvent) {
        guard live,!departed else{return}
        switch event {
        case .delivery: withAnimation(reduce ? nil : .spring(duration:0.23)){count=scene.world.delivered.count}
        case .crash:
            if request.city.number==1 && scene.world.cause == .past {encounters+=1}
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
            if scene.demo != nil {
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
    @State private var start=Date()
    var body:some View {
        VStack(spacing:28) {
            Text(book.text("Those sleighs follow your earlier path.","Эти сани повторяют твой путь")).font(.title2.bold()).multilineTextAlignment(.center)
            TimelineView(.animation) { c in
                let t=min(6,c.date.timeIntervalSince(start))
                Canvas { ctx,s in
                    func position(_ t:Double) -> CGPoint {
                        CGPoint(x:s.width*(0.11+0.78*t/6),y:s.height*(0.52+0.32*cos(t)))
                    }
                    var path=Path()
                    path.move(to:position(0))
                    for j in 0...Int(t*40) {path.addLine(to:position(Double(j)/40))}
                    ctx.stroke(path,with:.color(.winterGold),style:StrokeStyle(lineWidth:4,dash:[6,5]))
                    for i in 0...1 where t>Double(i)*1.8 {
                        let p=position(t-Double(i)*1.8)
                        ctx.draw(Image(uiImage:UIImage(named:i==0 ? "sleigh":"past") ?? UIImage()),
                                 in:CGRect(x:p.x-24,y:p.y-24,width:48,height:48))
                    }
                }
            }.frame(height:240)
            Button(book.text("Done","Готово")){dismiss()}.buttonStyle(StoryButtonStyle())
        }.padding(28).frame(maxWidth: 510)
            .foregroundStyle(Color.winterCream)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { StoryLandscape() }
    }
}
