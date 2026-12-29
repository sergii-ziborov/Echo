import SpriteKit
import SwiftUI

struct WatchRunView: View {
    @State private var run: WatchRun
    @Environment(\.scenePhase) private var visibility

    private let album: () -> Void

    init(city: City, album: @escaping () -> Void) {
        self.album = album
        _run = State(initialValue: WatchRun(city: city))
    }

    var body: some View {
        let city = run.world.city
        ZStack {
            Winter.sky
            VStack(spacing: 0) {
                RemoteHUD(count: run.delivered, total: city.houses.count,
                          second: run.echoSecond, pause: run.pause)
                WristTownView(city: city, provider: run.frame)
                    .id(run.attempt)
                    .modifier(WatchGesture(steer: run.steer, rewind: run.rewind))
                    .overlay { if run.phase == .ready { WristHint(city: city) } }
            }
            if run.saveFailed {
                VStack {
                    Text(Winter.text("saveIssue")).multilineTextAlignment(.center)
                    Button(Winter.text("saveAgain")) { run.saveWin() }
                }
                .padding().background(Winter.sky)
            } else if !run.phase.acceptsInput {
                WatchFlightMenu(phase: run.phase, canRewind: run.canRewind, final: city.number == City.all.count,
                                remote: false, resume: run.pause, retry: { run.start(city) },
                                rewind: run.rewind, next: advance)
            }
        }
        .ignoresSafeArea()
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: visibility) { _, new in
            if new != .active, run.phase == .flying { run.pause() }
        }
    }

    private func advance() {
        let index = run.world.city.number
        guard run.phase == .won, !run.saveFailed else { return }
        guard !run.replay, City.all.indices.contains(index) else { album(); return }
        run.start(City.all[index])
    }
}

struct WristTownView: View {
    let city: City
    let provider: @MainActor (Double) -> WristFrame?
    @State private var scene: WatchArenaScene?

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let scene { SpriteView(scene: scene, preferredFramesPerSecond: 30) }
                else { Winter.sky }
            }
            .onChange(of: geometry.size, initial: true) { _, size in
                guard scene == nil, size.width > 5, size.height > 5 else { return }
                scene = WatchArenaScene(city: city, size: size, nextFrame: provider)
            }
        }
    }
}
