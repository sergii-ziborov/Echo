import Foundation
import WatchConnectivity

/// The phone is authoritative. Watch input is scoped to one world, so a
/// delayed joystick packet can never start the next city or retry a new run.
@MainActor
final class FlightPhoneLink: NSObject {
    static let shared = FlightPhoneLink()
    typealias Action = @MainActor () -> Void

    var onScore: (@MainActor (Int, Bool) -> Void)?
    private(set) var journey = WristJourney.load()
    var visitIndex = 0
    var endless = false
    var replay = false
    private(set) var revision: UInt32 = 0
    private var confirmed = false
    private var controlled = false
    private var rewindCount = 0
    private weak var owner: AnyObject?
    private weak var world: FlightWorld?
    private var steer: (@MainActor (Vec2?) -> Void)?
    private var pause: Action?
    private var retry: Action?
    private var rewind: Action?
    private var stick: Vec2?
    private var paused = false
    private var activated = false
    private var serial: UInt64 = 0
    private(set) var run: UInt64 = 0
    private var inputSerial: UInt64 = 0
    private var lastContact: TimeInterval = -.infinity
    private var lastStick: TimeInterval = -.infinity
    private var lastSent: TimeInterval = -.infinity
    private var window = FlightWindow()

    func activate() {
        guard !activated, WCSession.isSupported() else { return }
        activated = true
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func attach(owner: AnyObject, steer: @escaping @MainActor (Vec2?) -> Void,
                pause: @escaping Action, retry: @escaping Action, rewind: @escaping Action) {
        release()
        self.owner = owner
        self.steer = steer
        self.pause = pause
        self.retry = retry
        self.rewind = rewind
        world = nil
    }

    func detach(owner: AnyObject) {
        guard self.owner === owner else { return }
        release()
        confirmed = false
        controlled = false
        self.owner = nil
        world = nil
        steer = nil
        pause = nil
        retry = nil
        rewind = nil
    }

    private func release() {
        if stick != nil { steer?(nil) }
        stick = nil
    }

    private func stop() {
        release()
        lastContact = -.infinity
        confirmed = false
        revision &+= 1
        inputSerial = 0
        let mustPause = controlled && !paused && world?.phase == .playing
        controlled = false
        if mustPause { pause?() }
    }

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    func tick(owner: AnyObject, world: FlightWorld, paused: Bool) {
        tick(owner: owner, world: world, paused: paused, at: now)
    }

    func tick(owner: AnyObject, world: FlightWorld, paused: Bool, at t: TimeInterval) {
        guard self.owner === owner else { return }
        if self.world !== world {
            release()
            self.world = world
            run = UInt64.random(in: 1 ... .max)
            lastSent = -.infinity
            revision = 0
            rewindCount = world.rewinds
            confirmed = false
            controlled = false
            inputSerial = 0
        } else if rewindCount != world.rewinds || self.paused != paused {
            release()
            confirmed = false
            revision &+= 1
            rewindCount = world.rewinds
        }
        self.paused = paused
        if lastContact.isFinite && t - lastContact >= FlightWire.disconnectTimeout {
            stop()
            return
        }
        if paused || world.phase != .playing || t - lastStick > FlightWire.stickTimeout {
            release()
        } else if let stick {
            steer?(RemoteSteering.target(stick: stick, player: world.player))
        }
        guard activated, t - lastContact < FlightWire.disconnectTimeout,
              t - lastSent >= 1.0 / 20 else { return }
        let link = WCSession.default
        guard link.activationState == .activated, link.isReachable else { stop(); return }
        let number = serial &+ 1
        guard window.reserve(number, now: t) else { return }
        serial = number
        lastSent = t
        let frame = WristFrame(world: world, paused: paused, run: run, revision: revision,
                               sequence: serial, visitIndex: visitIndex, endless: endless, replay: replay)
        link.sendMessageData(frame.data, replyHandler: { @Sendable [weak self] _ in
            Task { @MainActor in self?.window.finish(number) }
        }, errorHandler: { @Sendable [weak self] _ in
            Task { @MainActor in self?.window.finish(number) }
        })
    }

    func apply(_ input: FlightInput, at t: TimeInterval) {
        guard owner != nil, let world else { return }
        if case .hello(let level) = input.command {
            if lastContact.isFinite && t - lastContact >= FlightWire.disconnectTimeout { stop() }
            if input.run == 0 && level == 0 {
                // Discovery only grants permission to send a recipe. The watch
                // must name this attempt, revision and city before steering it.
                lastContact = t
            } else if input.run == run, input.revision == revision,
                      level == UInt32(world.city.number), input.sequence > inputSerial {
                confirmed = true
                lastContact = t
                inputSerial = input.sequence
            }
            return
        }
        guard confirmed, input.run == run, input.revision == revision,
              input.sequence > inputSerial, rewindCount == world.rewinds,
              t - lastContact < FlightWire.disconnectTimeout else { return }
        inputSerial = input.sequence
        lastContact = t
        switch input.command {
        case .stick(let vector):
            guard !paused, world.phase == .playing else { return }
            controlled = true
            stick = vector
            lastStick = t
            steer?(RemoteSteering.target(stick: vector, player: world.player))
        case .release: release()
        case .pause:
            guard world.phase == .playing else { return }
            release()
            pause?()
        case .rewind:
            guard !endless, world.phase == .crashed, world.canRewind else { return }
            release()
            rewind?()
        case .retry:
            guard world.phase == .crashed else { return }
            confirmed = false
            release()
            retry?()
        case .hello, .dash: break
        }
    }

    func resetWristProgress() throws {
        var reset = journey
        reset.reset()
        try reset.save()
        journey = reset
        onScore?(0, false)
        sync()
    }

    private func sync() {
        guard activated, WCSession.default.activationState == .activated,
              WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        try? WCSession.default.updateApplicationContext(journey.payload)
    }

    private func report(_ incoming: WristJourney?) {
        guard let incoming else { sync(); return }
        var merged = journey
        if merged.merge(incoming) {
            do { try merged.save() } catch { return }
            journey = merged
            onScore?(merged.score, false)
        }
        if incoming != journey { sync() }
    }
}

extension FlightPhoneLink: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
                             error: Error?) {
        let scores = WristJourney.decode(session.receivedApplicationContext)
        Task { @MainActor in self.report(scores) }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {
        Task { @MainActor in self.stop() }
    }

    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in
            if reachable { self.sync() } else { self.stop() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData data: Data,
                             replyHandler: @escaping (Data) -> Void) {
        guard let input = FlightInput(data: data) else { replyHandler(Data([0])); return }
        replyHandler(Data([FlightWire.version]))
        Task { @MainActor in self.apply(input, at: self.now) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        let scores = WristJourney.decode(context)
        Task { @MainActor in self.report(scores) }
    }
}
