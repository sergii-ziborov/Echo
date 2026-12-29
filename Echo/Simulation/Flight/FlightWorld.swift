import Foundation

enum FlightPhase: Equatable, Sendable {
    case playing, crashed, won
}

enum FlightCrash: Equatable, Sendable {
    case past, tower, aircraft
}

enum FlightEvent: Equatable, Sendable {
    case delivery(Int), copy, roof(Vec2), star, crash, won
    case pickup(FlightTreat), used(FlightTreat)
}

/// Deterministic 60 Hz simulation. There is no presentation, I/O or wall clock
/// here. A nil target denotes a released finger, not a command to fly home.
final class FlightWorld {
    static let tickDuration = 1.0 / 60
    static let coreRadius = 24.0
    static let stoppingDistance = 18.0
    /// Each unique delivery adds 0.3% of the sleigh’s starting speed.
    private static let gainPerGift = 0.003

    let city: City
    let treatSpots: [TreatSpot]
    let relaxed: Bool
    let endless: Bool
    private(set) var phase: FlightPhase = .playing
    private(set) var cause: FlightCrash?
    private(set) var echoes: [Vec2] = []
    private(set) var aircraft: [Aircraft] = []
    private(set) var rewinds = 0
    private(set) var needsPause = false
    /// Separate from the bounded physics history. Used for the album and trails.
    private(set) var path: [Vec2]
    #if DEBUG
    private(set) var replay: FlightReplay
    #endif

    private var state: FlightSnapshot
    private var history: FlightHistory
    private var accumulator = 0.0
    private var awaitingMovement = true
    private var frozen = true

    var tickIndex: Int { state.tick }
    var time: TimeInterval { Double(tickIndex) / 60 }
    var echoInterval: TimeInterval { city.echoInterval }
    var hasStarted: Bool { tickIndex > 0 }
    var player: Vec2 { state.player }
    var velocity: Vec2 { state.velocity }
    var distance: Double { state.distance }
    var delivered: Set<Int> { state.delivered }
    var dangerousEchoes: Set<Int> { state.dangerous }
    var treats: TreatPouch { state.treats }
    var protected: Bool { tickIndex < state.protectedUntil }
    var eaveHits: [Int: Int] { state.eaveHits }
    var lastTumbleTick: Int? { state.tumbleTick }
    var boostRemaining: TimeInterval {
        guard let pickup = state.pickupTick else { return 0 }
        return Double(max(0, pickup + 180 - tickIndex)) / 60
    }
    var star: Vec2? {
        guard state.pickupTick == nil, let t = city.starTick, t < tickIndex, tickIndex <= t + 240 else { return nil }
        return city.starPosition
    }
    var nextEchoIn: TimeInterval? {
        guard echoes.count < city.echoLimit else { return nil }
        return Double((echoes.count + 1) * city.echoTicks - tickIndex) / 60
    }
    var canRewind: Bool { phase == .crashed && !endless && (relaxed || rewinds == 0) }
    private var fraction: Double { frozen || phase != .playing ? 1 : min(1, accumulator * 60) }
    var interpolatedPlayer: Vec2 {
        guard tickIndex > 0 else { return player }
        return history.position(at: tickIndex - 1).lerp(player, fraction)
    }
    var interpolatedEchoes: [Vec2] {
        echoes.enumerated().map { i, echo in
            let t = tickIndex - (i + 1) * city.echoTicks
            return history.position(at: max(0, t - 1)).lerp(echo, fraction)
        }
    }

    init(city: City, relaxed: Bool = false, endless: Bool = false) {
        self.city = city
        treatSpots = city.treatSpots
        self.endless = endless
        self.relaxed = relaxed && !endless
        let ready = FlightSnapshot(player: city.arrival)
        state = ready
        history = FlightHistory(start: ready, delay: city.echoTicks, copies: city.echoLimit)
        path = [city.arrival]
        #if DEBUG
        replay = FlightReplay(city: city, relaxed: self.relaxed, endless: endless)
        #endif
    }

    func resetClock() {
        awaitingMovement = true
        frozen = true
        needsPause = false
        accumulator = 0
    }

    @discardableResult
    func step(dt: TimeInterval, target: Vec2?) -> [FlightEvent] {
        guard phase == .playing, !needsPause, dt.isFinite, dt > 0 else { return [] }
        let destination = target.flatMap { point -> Vec2? in
            guard point.x.isFinite, point.y.isFinite else { return nil }
            return City.movementBounds.closestPoint(to: point)
        }
        if dt > 0.25 {
            resetClock()
            needsPause = hasStarted
            return []
        }
        if awaitingMovement {
            guard let destination, destination.distance(to: player) > Self.stoppingDistance else { return [] }
        }
        if relaxed && destination == nil {
            frozen = true
            return []
        }
        frozen = false
        accumulator += dt
        var events: [FlightEvent] = []
        while accumulator + 1e-10 >= Self.tickDuration && phase == .playing {
            accumulator = max(0, accumulator - Self.tickDuration)
            awaitingMovement = false
            tick(target: destination, events: &events)
        }
        return events
    }

    private func tick(target: Vec2?, events: inout [FlightEvent]) {
        #if DEBUG
        replay.record(target: target)
        #endif
        let origin = player
        let oldEchoes = echoes
        let delta = (target ?? origin) - origin
        state.tick += 1
        // Read the previous tick's set so a rewind restores the load exactly.
        // Echoes replay recorded positions and never apply this multiplier again.
        let speed = city.speed * (1 + Double(state.delivered.count) * Self.gainPerGift) * boostScale()
        let movement = delta.length > Self.stoppingDistance
            ? delta.normalized() * min(speed / 60, delta.length) : .zero
        let segments = FlightSegment.path(from: origin, by: movement, around: city.landmarks)
        updateTraffic()
        if oldEchoes.count < echoes.count { events.append(.copy) }
        let hits = contacts(on: segments, from: oldEchoes, aimingAt: target)
        let endTime = resolve(hits, events: &events)
        for segment in segments where segment.lower <= endTime {
            let end = segment.location(at: endTime)
            state.distance += segment.start.distance(to: end)
            state.player = end
        }
        state.velocity = phase == .playing ? (player - origin) * 60 : .zero
        path.append(player)
        guard phase == .playing else { return }
        for i in echoes.indices where !state.dangerous.contains(i) {
            let age = tickIndex - (i + 1) * city.echoTicks
            let gap = player.distance(to: echoes[i])
            if (age == 24 && gap > 48) || (age > 24 && gap >= 72) { state.dangerous.insert(i) }
        }
        snow(on: segments, events: &events)
        history.save(state)
    }

    private func boostScale() -> Double {
        guard let start = state.pickupTick else { return 1 }
        let j = tickIndex - start
        guard (1...180).contains(j) else { return 1 }
        return 1 + 0.25 * min(1, Double(j) / 15, Double(181 - j) / 15)
    }

    private func updateTraffic() {
        let count = min(city.echoLimit, tickIndex / city.echoTicks)
        echoes = (0..<count).map { history.position(at: tickIndex - ($0 + 1) * city.echoTicks) }
        aircraft = city.airways.enumerated().compactMap { i, flight in
            if relaxed && flight.kind == .jet { return nil }
            return flight.aircraft(at: tickIndex, id: i)
        }
    }

    private func contacts(on segments: [FlightSegment], from old: [Vec2], aimingAt target: Vec2?) -> [FlightContact] {
        var hits: [FlightContact] = []
        func check(_ a: Vec2, _ b: Vec2, _ radius: Double, _ kind: FlightContact.Kind) {
            for segment in segments {
                guard let u = segment.entry(a, b, radius: radius) else { continue }
                hits.append(FlightContact(time: u, kind: kind))
                break
            }
        }
        for house in city.houses where !state.delivered.contains(house.id) {
            check(house.position, house.position, house.radius, .house(house.id))
        }
        for spot in treatSpots where delivered.count >= spot.after && treats[spot.kind] == .available {
            check(spot.position, spot.position, 59, .pickup(spot.kind))
        }
        // A gingerbread man catches one near miss. Wait for the closest
        // approach so a direct hit never spends it or changes its timing.
        if treats.gingerbread == .held, let end = segments.last?.end {
            let miss = city.houses.filter { house in
                let reach = house.radius + 54
                // Passing a different roof on the way to a precise target
                // must not consume a charge or shortcut that delivery.
                guard !delivered.contains(house.id),
                      (target ?? player).distance(to: house.position) <= reach else { return false }
                let gap = player.distance(to: house.position)
                return gap > house.radius && gap <= reach &&
                    end.distance(to: house.position) >= gap
            }.min { player.distance(to: $0.position) < player.distance(to: $1.position) }
            if let miss { hits.append(FlightContact(time: 0, kind: .rescue(miss.id))) }
        }
        if tickIndex > state.protectedUntil {
            for i in old.indices where state.dangerous.contains(i) {
                check(old[i], echoes[i], 48, .hazard(.past))
            }
            for plane in aircraft where !plane.warning {
                let flight = city.airways[plane.id]
                guard tickIndex > flight.startTick else { continue }
                check(flight.point(at: tickIndex - 1), plane.position, 60, .hazard(.aircraft))
            }
        }
        if let star { check(star, star, 54, .star) }
        return FlightContact.ordered(hits)
    }

    private func resolve(_ contacts: [FlightContact], events: inout [FlightEvent]) -> Double {
        for contact in contacts {
            switch contact.kind {
            case .house(let id), .rescue(let id):
                guard state.delivered.insert(id).inserted else { continue }
                if case .rescue = contact.kind {
                    state.treats.gingerbread = .spent
                    events.append(.used(.gingerbread))
                }
                events.append(.delivery(id))
                if delivered.count == city.houses.count {
                    phase = .won
                    events.append(.won)
                    return contact.time
                }
            case .pickup(let kind):
                state.treats[kind] = .held
                events.append(.pickup(kind))
            case .hazard(let hazard):
                // One charge covers the whole crossing, including simultaneous
                // hazards. Give the lead time to get clear of the other team.
                if tickIndex <= state.protectedUntil { continue }
                if treats.milk == .held {
                    state.treats.milk = .spent
                    state.protectedUntil = tickIndex + 90
                    events.append(.used(.milk))
                    continue
                }
                cause = hazard
                phase = .crashed
                events.append(.crash)
                return contact.time
            case .star:
                state.pickupTick = tickIndex
                events.append(.star)
            }
        }
        return 1
    }

    /// A short preview only when projected player motion meets this replay.
    func prediction(for index: Int) -> [Vec2] {
        guard phase == .playing, state.dangerous.contains(index), threatens(index, within: 39) else { return [] }
        let start = tickIndex - (index + 1) * city.echoTicks
        return stride(from: 0, through: min(39, city.echoTicks), by: 3).map { history.position(at: start + $0) }
    }

    private func threatens(_ index: Int, within horizon: Int) -> Bool {
        let start = tickIndex - (index + 1) * city.echoTicks
        for j in 1...min(horizon, city.echoTicks) {
            let p = player + velocity * (Double(j) / 60)
            if p.distance(to: history.position(at: start + j)) <= 48 { return true }
        }
        return false
    }

    private func snow(on segments: [FlightSegment], events: inout [FlightEvent]) {
        for house in city.houses {
            let close = player.distance(to: house.position) < 165
            if state.touching.contains(house.id) {
                // A brief stop or a changed steering angle is not a second entry.
                if player.distance(toSegmentFrom: house.eaveSegment.0, to: house.eaveSegment.1) > 38 {
                    state.touching.remove(house.id)
                }
                continue
            }
            guard close, segments.contains(where: { $0.touchesEave(house, until: 1) }) else { continue }
            state.touching.insert(house.id)
            guard tickIndex - (state.eaveHits[house.id] ?? -180) >= 180 else { continue }
            state.eaveHits[house.id] = tickIndex
            events.append(.roof(house.eave))
            if tickIndex - (state.tumbleTick ?? -420) >= 420,
               !city.houses.contains(where: { !delivered.contains($0.id) && player.distance(to: $0.position) <= 90 }),
               !state.dangerous.contains(where: { threatens($0, within: 45) }),
               !aircraft.contains(where: { craft in
                   guard !craft.warning else { return false }
                   let delta = player - craft.position
                   return Vec2.zero.distance(toSegmentFrom: delta, to: delta + (velocity - craft.velocity) * 0.75) <= 60
               }) { state.tumbleTick = tickIndex }
        }
    }

    @discardableResult
    func rewind() -> Bool {
        guard canRewind else { return false }
        state = history.rewind(to: max(0, tickIndex - 180))
        state.velocity = .zero
        state.protectedUntil = max(state.protectedUntil, tickIndex > 0 ? tickIndex + 30 : 0)
        path.removeSubrange((tickIndex + 1)..<path.count)
        history.save(state)
        updateTraffic()
        #if DEBUG
        replay.recordRewind()
        #endif
        rewinds += 1
        phase = .playing
        cause = nil
        resetClock()
        return true
    }
}
