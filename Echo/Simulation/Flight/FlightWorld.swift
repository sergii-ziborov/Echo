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

/// Holding a roof lets the lead clear it for the last pair and the sleigh.
/// A new drag always takes precedence, including during the approach.
struct FlightFlyby {
    let target: Vec2
    let exit: Vec2
    let house: Int

    init(city: City, target: Vec2, origin: Vec2, incoming: Vec2, house: Int,
         clearance: (Vec2) -> Double) {
        self.target = target
        self.house = house
        let bearing = atan2(incoming.y, incoming.x)
        // Prefer continuing straight. Near an edge or a spire choose the
        // shallowest clear turn that fits the whole team inside the map.
        var best = City.bounds.center
        var score = Double.infinity
        for i in -12...12 {
            let angle = bearing + Double(i) * .pi / 12
            let end = origin + Vec2(x: cos(angle), y: sin(angle)) * 370
            guard City.movementBounds.contains(end),
                  city.landmarks.allSatisfy({ $0.position.distance(toSegmentFrom: origin, to: end) >= $0.radius + 26 })
            else { continue }
            let cost = abs(Double(i)) + end.distance(to: City.bounds.center) / 1500
                + max(0, 80 - clearance(end))
            if cost < score { score = cost; best = end }
        }
        exit = best
    }
}

/// Deterministic 60 Hz simulation. There is no presentation, I/O or wall clock
/// here. A nil target denotes a released finger, not a command to fly home.
final class FlightWorld {
    static let tickDuration = 1.0 / 60
    /// Real seconds per simulation tick. A faster night shortens the whole
    /// clock, keeping aircraft, replays, pickups and Santa on the same route.
    let tickInterval: TimeInterval
    static let coreRadius = 24.0
    private static let echoContact = 2 * coreRadius
    private static let santaContact = 42.0 // smaller silver sleigh, clear of its reins
    static let stoppingDistance = 18.0
    /// Each unique delivery adds 0.3% of the sleigh’s starting speed.
    private static let gainPerGift = 0.003

    let city: City
    let treatSpots: [TreatSpot]
    let relaxed: Bool
    let endless: Bool
    private(set) var phase: FlightPhase = .playing
    private(set) var cause: FlightCrash?
    private(set) var airImpact: AircraftImpact?
    private(set) var santaImpact: Vec2?
    var impactPosition: Vec2 { airImpact?.position ?? santaImpact ?? player }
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
    var time: TimeInterval { Double(tickIndex) * tickInterval }
    var echoInterval: TimeInterval { Double(city.echoTicks) * tickInterval }
    var hasStarted: Bool { tickIndex > 0 }
    var player: Vec2 { state.player }
    var santaPosition: Vec2 { player + state.harness.seatOffset }
    var velocity: Vec2 { state.velocity }
    var distance: Double { state.distance }
    var delivered: Set<Int> { state.delivered }
    // Rewinding restores these times with the corresponding houses. An
    // undone delivery cannot be counted again toward the same streak.
    var madeExpressRun: Bool {
        zip(state.deliveryTicks, state.deliveryTicks.dropFirst(2)).contains {
            Double($1 - $0) * tickInterval <= 5 + 1e-9
        }
    }
    var deliveredWithStar: Bool {
        guard let star = state.pickupTick else { return false }
        return state.deliveryTicks.contains { $0 > star && $0 <= star + 180 }
    }
    var dangerousEchoes: Set<Int> { state.dangerous }
    var treats: TreatPouch { state.treats }
    var protected: Bool { tickIndex < state.protectedUntil }
    var eaveHits: [Int: Int] { state.eaveHits }
    var lastTumbleTick: Int? { state.tumbleTick }
    var boostRemaining: TimeInterval {
        guard let pickup = state.pickupTick else { return 0 }
        return Double(max(0, pickup + 180 - tickIndex)) * tickInterval
    }
    var star: Vec2? {
        guard state.pickupTick == nil, let t = city.starTick, t < tickIndex, tickIndex <= t + 240 else { return nil }
        return city.starPosition
    }
    var nextEchoIn: TimeInterval? {
        guard echoes.count < city.echoLimit else { return nil }
        return Double((echoes.count + 1) * city.echoTicks - tickIndex) * tickInterval
    }
    var canRewind: Bool { phase == .crashed && !endless && (relaxed || rewinds == 0) }
    private var fraction: Double { frozen || phase != .playing ? 1 : min(1, accumulator / tickInterval) }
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
        tickInterval = Self.tickDuration / (endless ? city.clockRate : 1)
        treatSpots = city.treatSpots
        self.endless = endless
        self.relaxed = relaxed && !endless
        let dir = (city.houses.first?.position ?? city.arrival) - city.arrival
        let bearing = atan2(dir.y, dir.x)
        let scale = city.miniature ? FlightHarness.watchScale : 1
        let harness = FlightHarness(departure: bearing, origin: city.arrival, scale: scale)
        let silver = FlightHarness(departure: bearing, origin: city.arrival, scale: scale * FlightHarness.echoScale)
        let ready = FlightSnapshot(player: city.arrival, harness: harness, silverHarness: silver)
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
        while accumulator + 1e-10 >= tickInterval && phase == .playing {
            accumulator = max(0, accumulator - tickInterval)
            awaitingMovement = false
            tick(target: destination, events: &events)
        }
        return events
    }

    private func course(toward target: Vec2?) -> Vec2 {
        guard let target else { state.flyby = nil; return .zero }
        if treats.gingerbread == .held {
            for house in city.houses where !delivered.contains(house.id) &&
                target.distance(to: house.position) <= house.radius + 54 &&
                player.distance(to: house.position) <= house.radius + 90 {
                state.lastAim[house.id] = distance
            }
        }
        if let flyby = state.flyby, flyby.target.distance(to: target) < 32 {
            return delivered.contains(flyby.house) ? .zero : flyby.exit - player
        }
        state.flyby = nil
        let delta = target - player
        guard delta.length <= Self.stoppingDistance,
              let house = city.houses.first(where: { house in
                  guard !delivered.contains(house.id) else { return false }
                  let reach = house.radius + (treats.gingerbread == .held ? 54 : 0)
                  return player.distance(to: house.position) <= reach
              }) else { return delta }
        let flyby = FlightFlyby(city: city, target: target, origin: player,
                                incoming: velocity, house: house.id, clearance: clearance)
        state.flyby = flyby
        return flyby.exit - player
    }

    /// A held roof must not steer the lead into a crossing on the way out.
    /// Only sample established history. A newly forming copy is harmless.
    private func clearance(to exit: Vec2) -> Double {
        var gap = Double.infinity
        let step = (exit - player).normalized() * (city.speed / 60)
        for ahead in stride(from: 3, through: city.miniature ? 78 : 70, by: 3) {
            let point = player + step * Double(ahead)
            for i in echoes.indices {
                let t = tickIndex + ahead - (i + 1) * city.echoTicks
                if t >= 24 && t <= tickIndex { gap = min(gap, history.position(at: t).distance(to: point)) }
            }
            for flight in city.airways where !(relaxed && flight.kind == .jet) {
                let t = tickIndex + ahead
                if (flight.startTick...flight.endTick).contains(t) {
                    gap = min(gap, flight.point(at: t).distance(to: point) - 12)
                }
            }
        }
        return gap
    }

    /// Keep some momentum when the player changes direction in mid-flight.
    /// Reaching a held waypoint is a deliberate brake, so short precision
    /// moves and the assisted departure from a roof remain responsive.
    private func displacement(delta: Vec2, speed: Double, released: Bool) -> Vec2 {
        if released {
            let pace = velocity.length
            let braking = speed / 10
            guard pace > braking + 1e-8 else { return .zero }
            return velocity * ((pace - braking) / pace / 60)
        }
        guard delta.length > Self.stoppingDistance else { return .zero }
        let desired = delta.normalized() * min(speed / 60, delta.length)
        guard !state.reachedAim, velocity.length > 0.01 else { return desired }
        let current = velocity / 60
        let change = desired - current
        let limit = speed / 60 * 0.24
        return change.length > limit ? current + change.normalized() * limit : desired
    }

    private func tick(target: Vec2?, events: inout [FlightEvent]) {
        #if DEBUG
        replay.record(target: target)
        #endif
        let origin = player
        let oldEchoes = echoes
        let delta = course(toward: target)
        state.tick += 1
        // Read the previous tick's set so a rewind restores the load exactly.
        // Echoes replay recorded positions and never apply this multiplier again.
        let speed = city.speed * (1 + Double(state.delivered.count) * Self.gainPerGift) * boostScale()
        let movement = displacement(delta: delta, speed: speed, released: target == nil)
        let segments = FlightSegment.path(from: origin, by: movement, around: city.landmarks)
        updateTraffic()
        if oldEchoes.count < echoes.count { events.append(.copy) }
        let leadEnd = segments.last?.end ?? origin
        var team = state.harness
        team.advance(by: leadEnd - origin, near: leadEnd)
        let sleigh = FlightSegment(start: santaPosition, end: leadEnd + team.seatOffset, lower: 0, upper: 1)
        let hits = contacts(on: segments, sleigh: sleigh, team: team, from: oldEchoes)
        let endTime = resolve(hits, events: &events)
        for segment in segments where segment.lower <= endTime {
            let end = segment.location(at: endTime)
            state.distance += segment.start.distance(to: end)
            state.player = end
        }
        if endTime == 1 { state.harness = team }
        else { state.harness.advance(by: player - origin, near: player) }
        state.velocity = phase == .playing ? (player - origin) * 60 : .zero
        state.reachedAim = target.map { player.distance(to: $0) <= Self.stoppingDistance } ?? false
        path.append(player)
        guard phase == .playing else { return }
        // Record one compact silver rig for all delays. Scaling the live
        // seat vector would cut across bends and miss the rendered sleigh.
        state.silverHarness.advance(by: player - origin, near: player)
        for i in echoes.indices where !state.dangerous.contains(i) {
            let age = tickIndex - (i + 1) * city.echoTicks
            guard age >= 24 else { continue }
            let gap = min(player.distance(to: echoes[i]),
                          santaPosition.distance(to: history.position(at: age, santa: true)))
            if (age == 24 && gap > Self.echoContact) || gap >= 72 { state.dangerous.insert(i) }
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

    private func contacts(on segments: [FlightSegment], sleigh: FlightSegment,
                          team: FlightHarness, from old: [Vec2]) -> [FlightContact] {
        var hits: [FlightContact] = []
        func check(_ a: Vec2, _ b: Vec2, _ radius: Double, _ kind: FlightContact.Kind) {
            for segment in segments {
                guard let u = segment.entry(a, b, radius: radius) else { continue }
                hits.append(FlightContact(time: u, kind: kind))
                break
            }
        }
        // The initial berth can curl across a nearby roof on a small map.
        // Deliver only on the route actually flown after leaving the clock.
        let underway = distance + player.distance(to: segments.last?.end ?? player) >= state.harness.towLength
        for house in city.houses where underway && !state.delivered.contains(house.id) {
            if let time = sleigh.entry(house.position, house.position, radius: house.radius) {
                hits.append(FlightContact(time: time, kind: .house(house.id)))
            }
        }
        for spot in treatSpots where delivered.count >= spot.after && treats[spot.kind] == .available {
            check(spot.position, spot.position, 59, .pickup(spot.kind))
        }
        // A gingerbread man catches one near miss. Wait for the closest
        // approach so a direct hit never spends it or changes its timing.
        if underway && treats.gingerbread == .held {
            let miss = city.houses.filter { house in
                guard !delivered.contains(house.id), let aim = state.lastAim[house.id],
                      distance - aim <= 410 else { return false }
                let gap = sleigh.start.distance(to: house.position)
                return gap > house.radius && gap <= house.radius + 54 &&
                    sleigh.end.distance(to: house.position) > gap &&
                    sleigh.entry(house.position, house.position, radius: house.radius) == nil
            }.min { sleigh.start.distance(to: $0.position) < sleigh.start.distance(to: $1.position) }
            if let miss { hits.append(FlightContact(time: 0, kind: .rescue(miss.id))) }
        }
        if tickIndex > state.protectedUntil {
            for i in old.indices where state.dangerous.contains(i) {
                check(old[i], echoes[i], Self.echoContact, .hazard(.past))
                let age = tickIndex - (i + 1) * city.echoTicks
                let from = history.position(at: age - 1, santa: true)
                let to = history.position(at: age, santa: true)
                if let u = sleigh.entry(from, to, radius: Self.santaContact) {
                    hits.append(FlightContact(time: u, kind: .hazard(.past), santaImpact: sleigh.location(at: u)))
                }
            }
        }
        for plane in aircraft where !plane.warning {
            let flight = city.airways[plane.id]
            guard tickIndex > flight.startTick else { continue }
            let start = flight.point(at: tickIndex - 1)
            // Sweep each hitch independently so a bent team doesn't
            // collide across the empty inside of a tight turn.
            var first: FlightContact?
            func sweep(_ part: FlightSegment, radius: Double) {
                let reach = radius + (plane.kind == .helicopter ? 6 : 0)
                guard let u = part.entry(start, plane.position, radius: reach),
                      u < (first?.time ?? .infinity) else { return }
                let impact = AircraftImpact(flightID: plane.id, kind: plane.kind, position: part.location(at: u))
                first = FlightContact(time: u, kind: .hazard(.aircraft, impact))
            }
            for segment in segments { sweep(segment, radius: 60) }
            let lead = segments.last?.end ?? player
            for row in 0..<4 {
                let pair = FlightSegment(start: player + state.harness.pairOffset(row),
                                         end: lead + team.pairOffset(row), lower: 0, upper: 1)
                sweep(pair, radius: 65)
            }
            sweep(sleigh, radius: 62)
            if let first { hits.append(first) }
        }
        if let star { check(star, star, 54, .star) }
        return FlightContact.ordered(hits)
    }

    private func resolve(_ contacts: [FlightContact], events: inout [FlightEvent]) -> Double {
        // A slow crossing may outlast the shield. Once absorbed, that same
        // aircraft must clear every pair before another hit can count.
        let previous = state.shieldedCrossings
        state.shieldedCrossings = []
        for contact in contacts {
            switch contact.kind {
            case .house(let id), .rescue(let id):
                guard state.delivered.insert(id).inserted else { continue }
                state.deliveryTicks.append(tickIndex)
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
            case .hazard(let hazard, let impact):
                // One charge covers the whole crossing, including simultaneous
                // hazards. Give the lead time to get clear of the other team.
                if let impact, previous.contains(impact.flightID) || tickIndex <= state.protectedUntil {
                    state.shieldedCrossings.insert(impact.flightID)
                    continue
                }
                if tickIndex <= state.protectedUntil { continue }
                airImpact = impact
                santaImpact = contact.santaImpact
                if treats.milk == .held {
                    if let impact { state.shieldedCrossings.insert(impact.flightID) }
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
    func prediction(for index: Int, santa: Bool = false) -> [Vec2] {
        guard phase == .playing, state.dangerous.contains(index),
              threatens(index, within: 39, santa: santa) else { return [] }
        let start = tickIndex - (index + 1) * city.echoTicks
        return stride(from: 0, through: min(39, city.echoTicks), by: 3).map {
            history.position(at: start + $0, santa: santa)
        }
    }

    private func threatens(_ index: Int, within horizon: Int, santa: Bool = false) -> Bool {
        let start = tickIndex - (index + 1) * city.echoTicks
        let step = velocity / 60
        let pace = step.length
        for j in 1...min(horizon, city.echoTicks) {
            let p = santa ? state.harness.futureSeat(after: pace * Double(j)) ?? santaPosition
                          : player + step * Double(j)
            if p.distance(to: history.position(at: start + j, santa: santa)) <= (santa ? Self.santaContact : Self.echoContact) { return true }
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
               !state.dangerous.contains(where: { threatens($0, within: 45) || threatens($0, within: 45, santa: true) }),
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
        airImpact = nil
        santaImpact = nil
        resetClock()
        return true
    }
}
