import Foundation
import WatchKit

@MainActor
@Observable
final class WatchRun {
    private(set) var world: FlightWorld
    private(set) var phase = WristFrame.Phase.ready
    private(set) var delivered = 0
    private(set) var echoSecond: Int?
    private(set) var canRewind = false
    @ObservationIgnored private var stick: Vec2?
    private(set) var attempt = 0
    private(set) var saveFailed = false
    let replay: Bool
    private var needsRelease = false

    init(city: City) {
        replay = WatchStore.shared.progress.completed.contains(city.id)
        world = FlightWorld(city: city.wrist, relaxed: WatchStore.shared.relaxed)
        echoSecond = Int(ceil(world.echoInterval))
    }

    func steer(_ vector: Vec2?) {
        if vector == nil { needsRelease = false }
        stick = phase.acceptsInput && !needsRelease ? vector : nil
    }

    private func release() {
        needsRelease = needsRelease || stick != nil
        stick = nil
        world.resetClock()
    }

    func pause() {
        if phase == .paused { phase = world.hasStarted ? .flying : .ready }
        else if phase.acceptsInput { phase = .paused }
        release()
    }

    func rewind() {
        guard phase == .crashed, world.rewind() else { return }
        phase = world.hasStarted ? .flying : .ready
        stick = nil
        WatchStore.shared.haptic(.retry)
        _ = sync()
    }

    func start(_ city: City) {
        release()
        world = FlightWorld(city: City.all[city.number - 1].wrist, relaxed: world.relaxed)
        saveFailed = false
#if DEBUG
        waypoint = 0
#endif
        phase = .ready
        attempt += 1
        _ = sync()
    }

    func frame(_ dt: Double) -> WristFrame {
        guard phase.acceptsInput else { return sync() }
        let target = stick.flatMap { RemoteSteering.target(stick: $0, player: world.player) }
        let events: [FlightEvent]
#if DEBUG
        if autopilot {
            // Advance the audited route at 60 ticks on a 30 Hz watch, switching
            // the command at the exact tick where the dead zone is reached.
            if let holdAt, world.tickIndex >= holdAt { return sync() }
            demoTime += min(dt, 0.1)
            var recorded = [FlightEvent]()
            while demoTime >= FlightWorld.tickDuration {
                demoTime -= FlightWorld.tickDuration
                recorded += world.step(dt: FlightWorld.tickDuration, target: demoTarget())
                if let holdAt, world.tickIndex >= holdAt {
                    WatchCapture.signal("flight")
                    break
                }
            }
            events = recorded
        } else { events = world.step(dt: dt, target: target) }
#else
        events = world.step(dt: dt, target: target)
#endif
        if world.needsPause { pause() }
        for event in events {
            switch event {
            case .delivery: WatchStore.shared.haptic(.click)
            case .copy: WatchStore.shared.haptic(.directionDown)
            case .roof: WatchStore.shared.haptic(.click)
            case .star, .pickup: WatchStore.shared.haptic(.directionUp)
            case .used: WatchStore.shared.haptic(.success)
            case .crash:
                release()
                WatchStore.shared.haptic(.retry)
            case .won:
                release()
#if DEBUG
                if autopilot { break }
#endif
                saveWin()
            }
        }
        return sync()
    }

    func saveWin() {
        guard world.phase == .won else { return }
        do {
            try WatchStore.shared.record(world)
            saveFailed = false
            WatchStore.shared.haptic(.success)
        } catch { saveFailed = true }
    }

    private func sync() -> WristFrame {
        let snapshot = WristFrame(world: world, paused: phase == .paused)
        if snapshot.phase != phase { phase = snapshot.phase }
        if snapshot.echoSecond != echoSecond { echoSecond = snapshot.echoSecond }
        if snapshot.canRewind != canRewind { canRewind = snapshot.canRewind }
        let gifts = snapshot.delivered.nonzeroBitCount
        if gifts != delivered { delivered = gifts }
        return snapshot
    }

#if DEBUG
    @ObservationIgnored private let autopilot = ProcessInfo.processInfo.arguments.contains("-wrist-autopilot")
    @ObservationIgnored private var waypoint = 0
    @ObservationIgnored private var demoTime = 0.0
    @ObservationIgnored private let holdAt: Int? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-wrist-stop"), index + 1 < arguments.count else { return nil }
        return Int(arguments[index + 1])
    }()

    private func demoTarget() -> Vec2? {
        let route = world.city.route
        if waypoint >= route.count { waypoint = 0 }
        if route[waypoint].distance(to: world.player) <= 18 { waypoint += 1 }
        return waypoint < route.count ? route[waypoint] : nil
    }
#endif
}
