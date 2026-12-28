import Foundation
import WatchConnectivity

@MainActor
@Observable
final class WatchLink: NSObject {
    static let shared = WatchLink()

    private(set) var reachable = false
    private(set) var incompatible = false
    private(set) var receiver = WatchFrameReceiver()
    @ObservationIgnored private var active = false
    @ObservationIgnored private var opened = false
    @ObservationIgnored private var stick: Vec2?
    @ObservationIgnored private var pending: RemoteCommand?
    @ObservationIgnored private var sequence: UInt64 = 0
    @ObservationIgnored private var window = FlightWindow(prioritySlot: true)
    @ObservationIgnored private var sentAt: TimeInterval = -.infinity
    @ObservationIgnored private var helloAt: TimeInterval = -.infinity
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    func activate() {
        guard !active, WCSession.isSupported() else { return }
        active = true
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func sync(_ progress: WristJourney) {
        guard active, WCSession.default.activationState == .activated else { return }
        try? WCSession.default.updateApplicationContext(progress.payload)
    }

    func connect() {
        opened = true
        helloAt = -.infinity
        poll()
    }

    func disconnect() {
        if receiver.latest != nil { send(.release) }
        opened = false
        reset()
    }

    private func reset() {
        stick = nil
        pending = nil
        receiver.expire(now: .infinity)
    }

    func steer(_ direction: Vec2?) {
        if direction == nil, stick == nil { return }
        stick = direction
        if direction == nil { send(.release) }
        else { poll() }
    }

    func send(_ command: RemoteCommand) {
        guard opened, reachable, receiver.latest != nil else { return }
        stick = nil
        pending = command
        poll()
    }

    func poll() {
        guard opened, active, reachable else { return }
        let t = now
        if receiver.latest != nil, receiver.expired(now: t) { reset() }
        let command: RemoteCommand
        if helloAt == -.infinity, let frame = receiver.latest {
            command = .hello(level: UInt32(frame.cityNumber))
        } else if let pending { command = pending }
        else if let stick, receiver.latest?.phase.acceptsInput == true, t - sentAt >= 0.05 {
            command = .stick(stick)
        } else if t - helloAt >= FlightWire.helloPeriod {
            command = .hello(level: UInt32(receiver.latest?.cityNumber ?? 0))
        } else { return }
        let number = sequence &+ 1
        guard window.reserve(number, now: t, urgent: pending != nil) else { return }
        sequence = number
        pending = nil
        if case .hello = command { helloAt = t }
        if case .stick = command { sentAt = t }
        let input = FlightInput(run: receiver.latest?.run ?? 0, revision: receiver.latest?.revision ?? 0,
                                sequence: number, command: command)
        WCSession.default.sendMessageData(input.data, replyHandler: { @Sendable [weak self] response in
            Task { @MainActor in
                self?.window.finish(number)
                self?.incompatible = response.first != FlightWire.version
            }
        }, errorHandler: { @Sendable [weak self] _ in
            Task { @MainActor in self?.window.finish(number) }
        })
    }

    private func receive(_ frame: WristFrame) {
        guard opened else { return }
        let previous = receiver.latest
        guard receiver.receive(frame, now: now) else { return }
        if previous?.run != frame.run || previous?.revision != frame.revision {
            helloAt = -.infinity
            stick = nil
            pending = nil
            poll()
        }
        if !frame.phase.acceptsInput {
            stick = nil
            pending = nil
        }
        if previous?.run == frame.run, previous?.delivered != frame.delivered,
           (previous?.delivered.nonzeroBitCount ?? 0) < frame.delivered.nonzeroBitCount {
            WatchStore.shared.haptic(.click)
        }
    }

    private func reach(_ value: Bool) {
        reachable = value
        if value {
            sync(WatchStore.shared.progress)
            helloAt = -.infinity
            poll()
        } else { reset() }
    }
}

extension WatchLink: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
                             error: Error?) {
        let reachable = session.isReachable
        let incoming = WristJourney.decode(session.receivedApplicationContext)
        Task { @MainActor in
            WatchStore.shared.receive(incoming)
            self.reach(reachable)
            self.sync(WatchStore.shared.progress)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        guard let incoming = WristJourney.decode(context) else { return }
        Task { @MainActor in WatchStore.shared.receive(incoming) }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in self.reach(reachable) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData data: Data,
                             replyHandler: @escaping (Data) -> Void) {
        guard let frame = WristFrame(data: data) else {
            replyHandler(Data([0]))
            Task { @MainActor in
                self.incompatible = true
                self.reset()
            }
            return
        }
        replyHandler(Data([FlightWire.version]))
        Task { @MainActor in self.receive(frame) }
    }
}
