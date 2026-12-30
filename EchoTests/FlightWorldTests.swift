import XCTest
@testable import Echo

final class FlightWorldTests: XCTestCase {
    private let dt = FlightWorld.tickDuration
    private let right = Vec2(x: 940, y: 110)

    private func quietCity() -> City {
        var city = City.all[0]
        city.echoLimit = 0
        city.houses = [House(id: 0, position: Vec2(x: 520, y: 1360), radius: 64)]
        return city
    }

    @discardableResult
    private func run(_ w: FlightWorld, _ ticks: Int, _ target: Vec2?) -> [FlightEvent] {
        var events: [FlightEvent] = []
        for _ in 0..<ticks { events += w.step(dt: dt, target: target) }
        return events
    }

    func testLeadClearsRoofBeforeSantaThrowsAndHoldingWorksAtMapEdges() {
        for city in [City.all[0], City.all[0].wrist] {
            let w = FlightWorld(city: city)
            let roof = city.houses[0]
            let aim = roof.position - city.arrival
            var drawn = FlightHarness(departure: atan2(aim.y, aim.x), origin: city.arrival,
                                      scale: city.miniature ? FlightHarness.watchScale : 1)
            run(w, 89, roof.position)
            XCTAssertLessThan(w.player.distance(to: roof.position), 18)
            XCTAssertGreaterThan(w.santaPosition.distance(to: roof.position), roof.radius)
            XCTAssertTrue(w.delivered.isEmpty)
            for _ in 0..<95 where w.delivered.isEmpty {
                run(w, 1, roof.position)
                drawn.follow(w.path, through: w.tickIndex)
                XCTAssertEqual(w.santaPosition, w.player + drawn.seatOffset)
                XCTAssertTrue(City.movementBounds.contains(w.player))
            }
            XCTAssertEqual(w.delivered, [0])
            XCTAssertLessThanOrEqual(w.santaPosition.distance(to: roof.position), roof.radius)
            XCTAssertGreaterThan(w.player.distance(to: roof.position), 150)
            XCTAssertFalse(run(w, 30, roof.position).contains(.delivery(0)))
        }
    }

    func testReadyPauseLiftAndRelaxedFreeze() {
        let w = FlightWorld(city: City.all[0])
        run(w, 7200, nil)
        run(w, 120, Vec2(x: 518, y: 110))
        run(w, 120, Vec2(x: .nan, y: 50))
        XCTAssertEqual(w.path, [w.city.arrival])
        XCTAssertEqual(w.tickIndex, 0)
        run(w, 20, right)
        let position = w.player
        for step in 1...10 {
            run(w, 1, nil)
            XCTAssertEqual(w.velocity.x, w.city.speed * (1 - Double(step) / 10), accuracy: 1e-7)
        }
        XCTAssertEqual(w.player.x - position.x, 19.5, accuracy: 1e-7)
        let stopped = w.player
        run(w, 257, nil)
        XCTAssertEqual(w.player, stopped)
        XCTAssertEqual(w.velocity, .zero)
        XCTAssertEqual(w.echoes.count, 0)
        XCTAssertEqual(run(w, 1, nil), [.copy])
        XCTAssertEqual(w.echoes, [w.city.arrival])
        w.step(dt: 0.251, target: right)
        XCTAssertTrue(w.needsPause)
        run(w, 30, right)
        w.resetClock()
        run(w, 30, nil)
        XCTAssertEqual(w.tickIndex, 288)
        run(w, 1, right)
        XCTAssertEqual(w.tickIndex, 289)

        let slow = FlightWorld(city: City.all[0], relaxed: true)
        run(slow, 20, right)
        run(slow, 7200, nil)
        XCTAssertEqual(slow.tickIndex, 20)
        XCTAssertEqual(slow.player, position)
        XCTAssertTrue(slow.echoes.isEmpty)
    }

    func testMidFlightTurnCarriesMomentumThenSettlesAndReplays() throws {
        let w = FlightWorld(city: quietCity())
        run(w, 28, right)
        let start = w.player
        let up = Vec2(x: start.x, y: 1100)
        run(w, 1, up)
        XCTAssertGreaterThan(w.velocity.x, 0)
        XCTAssertGreaterThan(w.velocity.y, 0)
        XCTAssertLessThan(w.velocity.length, w.city.speed)
        run(w, 9, up)
        XCTAssertGreaterThan(w.player.x, start.x)
        XCTAssertGreaterThan(w.velocity.y, w.city.speed * 0.99)
        run(w, 4, nil)
        XCTAssertGreaterThan(w.velocity.y, 0)
        run(w, 2, right)
        #if DEBUG
        let played = try XCTUnwrap(w.replay.playback())
        XCTAssertEqual(w.path, played.path)
        XCTAssertEqual(w.santaPosition, played.santaPosition)
        XCTAssertEqual(w.velocity, played.velocity)
        #endif
    }

    func testFrameCadenceAndReplayAreIndependentOfDisplayClock() {
        let city = City.all[0]
        let targets = city.houses.map(\.position)
        // The same input breakpoints are fed to every display cadence, including
        // the odd tick at which a touch changes on a 30 Hz device.
        let holds = [89, 164, 107, 109, 210]
        var reference: [Vec2]?, referenceEvents: [FlightEvent]?
        for cadence in [[2.0], [1], [0.5], [0.25, 0.75, 3.5, 1.5, 2]] {
            let w = FlightWorld(city: city)
            var frame = 0, events: [FlightEvent] = []
            for (goal, ticks) in zip(targets, holds) {
                var remaining = Double(ticks)
                while remaining > 0 {
                    let duration = min(remaining, cadence[frame % cadence.count])
                    events += w.step(dt: duration * dt, target: goal)
                    frame += 1
                    remaining -= duration
                }
            }
            XCTAssertEqual(w.phase, .won)
            XCTAssertEqual(w.tickIndex, 656)
            if let reference { XCTAssertEqual(w.path, reference) }
            if let referenceEvents { XCTAssertEqual(events, referenceEvents) }
            reference = w.path
            referenceEvents = events
        }
    }

    func testRealCrashRewindCorrectedRouteAndSingleCompletion() throws {
        let city = City.all[0]
        let goals = city.houses.map(\.position)
        let w = FlightWorld(city: city)
        run(w, 89, goals[0])
        run(w, 155, goals[1])
        XCTAssertEqual(w.tickIndex, 244)
        XCTAssertEqual(w.velocity.length, city.speed * 1.003, accuracy: 1e-6)
        let original = w.path
        run(w, 200, goals[0])
        XCTAssertEqual(w.cause, .past)
        XCTAssertEqual(w.tickIndex, 387)
        XCTAssertEqual(w.delivered, [0, 1])
        XCTAssertTrue(w.rewind())
        XCTAssertFalse(w.rewind())
        XCTAssertEqual(w.path, Array(original.prefix(208)))
        XCTAssertEqual(w.tickIndex, 207)
        XCTAssertEqual(w.delivered, [0])
        XCTAssertTrue(w.protected)
        run(w, 300, nil)
        XCTAssertEqual(w.tickIndex, 207)
        run(w, 30, goals[1])
        XCTAssertFalse(w.protected)
        XCTAssertEqual(w.velocity.length, city.speed * 1.003, accuracy: 1e-6)
        var events = [FlightEvent]()
        for target in goals.dropFirst() {
            while (target == goals.last || w.player.distance(to: target) > 18) && w.phase == .playing && w.tickIndex < 700 {
                events += w.step(dt: dt, target: target)
            }
        }
        XCTAssertEqual(w.phase, .won)
        XCTAssertEqual(w.delivered.count, 5)
        XCTAssertEqual(w.rewinds, 1)
        XCTAssertEqual(events.filter { $0 == .won }.count, 1)
        XCTAssertEqual(w.tickIndex, 655)
        #if DEBUG
        let replay = try XCTUnwrap(w.replay.playback())
        XCTAssertEqual(w.path, replay.path)
        XCTAssertEqual(w.distance, replay.distance)
        XCTAssertEqual(w.delivered, replay.delivered)
        XCTAssertEqual(w.rewinds, replay.rewinds)
        #endif
    }

    func testOnlySantasMeetOnReturnAndRewindClearsImpact() throws {
        let city = City(1, "rov", "Test", "Тест", "", "", echoes: 1, every: 180,
                        start: (500, 700), houses: [(920, 700)], towers: [], airways: [], star: nil)
        for map in [city, city.wrist] {
            let w = FlightWorld(city: map)
            // Turn back before the copy appears. The leaders have already
            // passed each other when the two trailing seats come together.
            let outbound = Vec2(x: 905, y: 700)
            let inbound = Vec2(x: 60, y: 700)
            run(w, 72, outbound)
            run(w, 135, inbound)
            XCTAssertEqual(w.dangerousEchoes, [0])
            XCTAssertFalse(w.prediction(for: 0, santa: true).isEmpty)
            XCTAssertTrue(w.prediction(for: 0).isEmpty)
            XCTAssertEqual(run(w, 45, inbound), [.crash])
            XCTAssertEqual(w.cause, .past)
            XCTAssertEqual(try XCTUnwrap(w.santaImpact).distance(to: w.santaPosition), 0, accuracy: 0.01)
            let lead = try XCTUnwrap(w.echoes.first)
            XCTAssertGreaterThan(w.player.distance(to: lead), 400)
            let scale = FlightHarness.echoScale * (map.miniature ? FlightHarness.watchScale : 1)
            var silver = FlightHarness(departure: 0, origin: map.arrival, scale: scale)
            silver.follow(w.path, through: w.tickIndex - map.echoTicks)
            XCTAssertLessThanOrEqual(w.santaPosition.distance(to: lead + silver.seatOffset), 42.01)
            #if DEBUG
            let replay = try XCTUnwrap(w.replay.playback())
            XCTAssertEqual(replay.santaImpact, w.santaImpact)
            #endif
            let hit = w.tickIndex
            XCTAssertTrue(w.rewind())
            XCTAssertNil(w.santaImpact)
            run(w, 72 - w.tickIndex, outbound)
            run(w, 180, inbound)
            XCTAssertEqual(w.tickIndex, hit)
            XCTAssertNotNil(w.santaImpact)
        }
    }

    func testOverlappingCopyNeedsSeparationAndNeverRearmsAtSeam() {
        var city = quietCity()
        city.echoLimit = 1
        city.echoTicks = 60
        let w = FlightWorld(city: city)
        run(w, 5, right)
        run(w, 90, nil)
        XCTAssertEqual(w.echoes, [w.player])
        XCTAssertTrue(w.dangerousEchoes.isEmpty)
        run(w, 17, right)
        // The leaders have cleared each other but the curved starting
        // berths still overlap. Both clocks must remain disarmed.
        XCTAssertGreaterThan(w.player.distance(to: w.echoes[0]), 72)
        XCTAssertTrue(w.dangerousEchoes.isEmpty)
        run(w, 22, right)
        XCTAssertTrue(w.dangerousEchoes.isEmpty)
        run(w, 1, right)
        XCTAssertEqual(w.dangerousEchoes, [0])
        XCTAssertTrue(w.prediction(for: 0).isEmpty)
        run(w, 35, city.arrival)
        XCTAssertEqual(w.cause, .past)
        XCTAssertNil(w.santaImpact)
        XCTAssertTrue(w.rewind())
        XCTAssertEqual(w.tickIndex, 0)
        XCTAssertFalse(w.protected)
        run(w, 95, right)
        XCTAssertEqual(w.dangerousEchoes, [0])
        run(w, 200, nil)
        XCTAssertEqual(w.cause, .past)
        XCTAssertNotNil(w.santaImpact)
        XCTAssertFalse(w.canRewind)
    }

    func testContactTimeWinsBeforeHazardAndOnTiesButNotAfter() {
        var city = quietCity()
        city.speed = 27000
        let plane = Airway(.plane, at: -35, right: false, from: 110, to: 110)
        city.airways = [plane]
        let impact = (plane.point(at: 0).x - 500 - 60) / (440 + 1160.0 / 300)
        for delta in [-0.1, 0, 0.0000005, 0.1] {
            let x = 500 - 297 + 440 * (impact + delta) + 64
            city.houses = [House(id: 0, position: Vec2(x: x, y: 110), radius: 64)]
            let w = FlightWorld(city: city)
            let events = run(w, 1, right)
            let wins = delta < 0.000001
            XCTAssertEqual(events, wins ? [.delivery(0), .won] : [.crash])
            XCTAssertEqual(w.distance, 440 * (impact + (wins ? delta : 0)), accuracy: 1e-6)
            XCTAssertEqual(w.player.x, 500 + w.distance, accuracy: 1e-6)
            XCTAssertTrue(run(w, 10, right).isEmpty)
        }
    }

    func testTowerStopsThenSlidesAndAllowsDeparture() {
        var city = quietCity()
        let tower = Landmark(id: "peak", name: "", position: Vec2(x: 700, y: 110), radius: 70)
        city.landmarks = [tower]
        let w = FlightWorld(city: city)
        run(w, 100, right)
        XCTAssertEqual(w.player.x, 606, accuracy: 1e-6)
        XCTAssertEqual(w.phase, .playing)
        for _ in 0..<25 {
            run(w, 1, Vec2(x: 900, y: 420))
            XCTAssertGreaterThanOrEqual(w.player.distance(to: tower.position), 94 - 1e-7)
        }
        XCTAssertGreaterThan(w.player.y, 160)
        run(w, 300, Vec2(x: -500, y: -500))
        XCTAssertTrue(City.movementBounds.contains(w.player))
        XCTAssertLessThanOrEqual(w.player.distance(to: Vec2(x: 52, y: 52)), 18)
    }

    func testHelicopterCircleIsTangentAndRejoinsItsOriginalCourse() throws {
        for right in [true, false] {
            let route = Airway(.helicopter, at: 180, right: right, from: 750, to: 1030, circle: true)
            let straight = Airway(.helicopter, at: 180, right: right, from: 750, to: 1030)
            let entry = route.startTick + route.kind.duration / 2
            let delay = route.endTick - straight.endTick
            XCTAssertEqual(delay, 192)
            XCTAssertNil(route.aircraft(at: route.startTick - 121, id: 0))
            XCTAssertTrue(try XCTUnwrap(route.aircraft(at: route.startTick - 120, id: 0)).warning)
            XCTAssertEqual(route.aircraft(at: route.startTick, id: 0)?.position, route.start)
            XCTAssertEqual(route.aircraft(at: entry, id: 0), straight.aircraft(at: entry, id: 0))
            let middle = try XCTUnwrap(route.aircraft(at: entry + delay / 2, id: 0))
            let cruise = try XCTUnwrap(straight.aircraft(at: entry, id: 0))
            XCTAssertGreaterThan(middle.position.distance(to: cruise.position), 180)
            XCTAssertLessThan((middle.velocity + cruise.velocity).length, 1e-8)
            XCTAssertEqual(route.aircraft(at: entry + delay, id: 0), cruise)
            XCTAssertEqual(route.aircraft(at: route.endTick, id: 0)?.position, route.end)
            XCTAssertNil(route.aircraft(at: route.endTick + 1, id: 0))

            // Sample backwards like a rewind, including both joins. Travel
            // per tick must match the velocity used for rendering the nose.
            for tick in (entry - 1...entry + delay + 1).reversed() {
                let craft = try XCTUnwrap(route.aircraft(at: tick, id: 0))
                XCTAssertFalse(craft.warning)
                XCTAssertEqual(craft.position, route.point(at: tick))
                XCTAssertEqual(craft.velocity.length, cruise.velocity.length, accuracy: 1e-8)
                let next = route.point(at: tick + 1)
                XCTAssertLessThan(next.distance(to: craft.position + craft.velocity / 60), 0.07)
            }
        }
    }

    func testHelicopterCanStrikeSantaOrMiddlePairWithLeaderInTheClear() throws {
        for rear in [true, false] {
            let height = rear ? 700 : 770
            let helicopter = Airway(.helicopter, at: 100, right: true, from: height, to: height)
            let city = City(1, "rov", "Test", "Тест", "", "", echoes: 0, every: 288,
                            start: rear ? (200, 700) : (500, 300),
                            houses: [rear ? (930, 700) : (500, 1350)], towers: [],
                            airways: [helicopter], star: nil)
            let target = rear ? Vec2(x: 780, y: 700) : Vec2(x: 500, y: 950)
            let w = FlightWorld(city: city)
            run(w, 90, target)
            XCTAssertTrue(try XCTUnwrap(w.aircraft.first).warning)
            XCTAssertEqual(w.phase, .playing)
            let events = run(w, 360, target)
            XCTAssertEqual(events.filter { $0 == .crash }.count, 1)
            XCTAssertEqual(w.cause, .aircraft)
            let impact = try XCTUnwrap(w.airImpact)
            XCTAssertEqual(impact.kind, .helicopter)
            let craft = try XCTUnwrap(w.aircraft.first)
            XCTAssertGreaterThan(craft.position.distance(to: w.player), 145)
            XCTAssertLessThanOrEqual(impact.position.distance(to: craft.position), 72)
            if rear {
                XCTAssertEqual(impact.position, w.santaPosition)
            } else {
                XCTAssertGreaterThan(impact.position.distance(to: w.santaPosition), 100)
                XCTAssertGreaterThan(impact.position.distance(to: w.player), 100)
            }
            XCTAssertTrue(w.rewind())
            XCTAssertNil(w.airImpact)
            XCTAssertTrue(run(w, 350, target).contains(.crash))
            XCTAssertEqual(w.airImpact, impact)
        }
    }

    func testOnlyLiveFlightCanHitAndCircleUsesTheVisiblePath() throws {
        let wait = Vec2(x: 500, y: 570)
        for circles in [false, true] {
            let flight = Airway(.helicopter, at: 120, right: true, from: 750, to: 750, circle: circles)
            let city = City(1, "rov", "Test", "Тест", "", "", echoes: 0, every: 288,
                            start: (500, 300), houses: [(500, 1350)], towers: [],
                            airways: [flight], star: nil)
            let world = FlightWorld(city: city)
            // Rewind must land on the approach. A stationary target within
            // the dead zone intentionally leaves a rewound flight paused.
            run(world, 170, Vec2(x: 500, y: 390))
            run(world, 450, wait)
            if circles {
                XCTAssertEqual(world.cause, .aircraft)
                XCTAssertTrue((301..<492).contains(world.tickIndex))
                XCTAssertLessThanOrEqual(flight.point(at: world.tickIndex).distance(to: world.player), 66.1)
                let strike = world.tickIndex
                XCTAssertTrue(world.rewind())
                run(world, 200, wait)
                XCTAssertEqual(world.tickIndex, strike)
                XCTAssertEqual(world.cause, .aircraft)
            } else {
                XCTAssertEqual(world.phase, .playing)
                XCTAssertNil(world.airImpact)
            }
        }

        let edge = Airway(.helicopter, at: 120, right: true, from: 750, to: 750)
        let city = City(1, "rov", "Test", "Тест", "", "", echoes: 0, every: 288,
                        start: (54, 600), houses: [(400, 1250)], towers: [],
                        airways: [edge], star: nil)
        let w = FlightWorld(city: city)
        let aim = Vec2(x: 54, y: 750)
        run(w, 119, aim)
        let marker = try XCTUnwrap(w.aircraft.first)
        XCTAssertTrue(marker.warning)
        XCTAssertLessThan(w.player.distance(to: marker.position), 40)
        XCTAssertEqual(w.phase, .playing)
        XCTAssertTrue(run(w, 60, aim).contains(.crash))
    }

    func testShieldCoversOneContinuousHelicopterCrossing() throws {
        var city = treatCity()
        city.airways = [
            Airway(.helicopter, at: 125, right: true, from: 200, to: 200),
            Airway(.helicopter, at: 375, right: false, from: 200, to: 200)
        ]
        let w = FlightWorld(city: city)
        let hold = Vec2(x: 600, y: 200)
        let events = run(w, 380, hold)
        XCTAssertEqual(events.filter { $0 == .used(.milk) }.count, 1)
        XCTAssertEqual(w.airImpact?.flightID, 0)
        XCTAssertEqual(w.phase, .playing)
        XCTAssertFalse(w.protected)
        XCTAssertEqual(w.treats.milk, .spent)
        XCTAssertTrue(run(w, 250, hold).contains(.crash))
        XCTAssertEqual(w.airImpact?.flightID, 1)
        XCTAssertEqual(w.cause, .aircraft)
        #if DEBUG
        let replay = try XCTUnwrap(w.replay.playback())
        XCTAssertEqual(w.path, replay.path)
        XCTAssertEqual(w.airImpact, replay.airImpact)
        #endif
    }

    func testAirTrafficIsOneWayWithAWarningAndRelaxedOmitsJet() throws {
        let jet = Airway(.jet, at: 180, right: true, from: 200, to: 900)
        XCTAssertNil(jet.aircraft(at: 59, id: 0))
        XCTAssertTrue(try XCTUnwrap(jet.aircraft(at: 60, id: 0)).warning)
        XCTAssertFalse(try XCTUnwrap(jet.aircraft(at: 180, id: 0)).warning)
        XCTAssertEqual(jet.aircraft(at: 180, id: 0)?.position, jet.start)
        XCTAssertEqual(jet.aircraft(at: 360, id: 0)?.position, jet.end)
        XCTAssertNil(jet.aircraft(at: 361, id: 0))
        XCTAssertNil(jet.aircraft(at: 1800, id: 0))
        var city = quietCity()
        city.airways = [jet]
        let w = FlightWorld(city: city, relaxed: true)
        run(w, 200, right)
        XCTAssertTrue(w.aircraft.isEmpty)
    }

    func testLighterLoadSpeedsUpNextTickAndStacksWithStar() {
        let city = City(1, "rov", "Test", "Тест", "", "", echoes: 0, every: 270,
                        start: (425, 600), houses: [(460, 600), (620, 600), (800, 1350)],
                        towers: [], airways: [], star: (915, 600, 110))
        let destination = Vec2(x: 940, y: 600)
        for route in [city, city.wrist] {
            let w = FlightWorld(city: route)
            for step in 1...111 {
                let before = w.delivered.count
                let events = run(w, 1, destination)
                XCTAssertEqual(w.velocity.length, 260 * (1 + Double(before) * 0.003), accuracy: 1e-6)
                if step == 111 { XCTAssertEqual(events, route.miniature ? [] : [.star]) }
            }
            XCTAssertEqual(w.delivered, [0, 1])
            let north = Vec2(x: w.player.x, y: 1200)
            run(w, 15, north)
            XCTAssertEqual(w.velocity.length, 261.56 * (route.miniature ? 1 : 1.25), accuracy: 1e-6)
            run(w, 165, nil)
            XCTAssertEqual(w.velocity, .zero)
            run(w, 1, north)
            XCTAssertEqual(w.velocity.length, 261.56, accuracy: 1e-6)

            let retry = FlightWorld(city: route)
            run(retry, 1, destination)
            XCTAssertEqual(retry.velocity.length, 260, accuracy: 1e-6)
        }
    }

    func testBoostRampsAndRewindStraddlesPickup() {
        var city = quietCity()
        city.starPosition = Vec2(x: 541, y: 110)
        city.starTick = 10
        let w = FlightWorld(city: city)
        XCTAssertEqual(run(w, 10, right), [])
        XCTAssertEqual(run(w, 1, right), [.star])
        XCTAssertEqual(w.boostRemaining, 3)
        run(w, 1, right)
        XCTAssertEqual(w.velocity.x, 260 * (1 + 0.25 / 15), accuracy: 1e-6)
        run(w, 14, right)
        XCTAssertEqual(w.velocity.x, 325, accuracy: 1e-6)
        run(w, 164, nil)
        run(w, 1, right)
        XCTAssertEqual(w.velocity.x, 260 * (1 + 0.25 / 15), accuracy: 1e-6)
        run(w, 1, right)
        XCTAssertEqual(w.velocity.x, 260, accuracy: 1e-6)
        for start in [0, 115] {
            city.airways = [Airway(.plane, at: start, right: true, from: 110, to: 110)]
            let world = FlightWorld(city: city)
            run(world, 11, right)
            run(world, 300, nil)
            XCTAssertEqual(world.cause, .aircraft)
            let collision = world.tickIndex
            XCTAssertTrue(world.rewind())
            XCTAssertEqual(world.tickIndex, max(0, collision - 180))
            if start == 0 {
                XCTAssertEqual(world.boostRemaining, 0)
                XCTAssertEqual(run(world, 11, right), [.star])
            } else {
                XCTAssertNil(world.star)
                XCTAssertEqual(world.boostRemaining, Double(191 - world.tickIndex) / 60, accuracy: 1e-8)
            }
        }
    }

    func testRelaxedAllowsSeveralRewindsAndEndlessNeverDoes() {
        var city = quietCity()
        city.airways = [Airway(.plane, at: 0, right: true, from: 110, to: 110)]
        for relaxed in [false, true] {
            let w = FlightWorld(city: city, relaxed: relaxed, endless: !relaxed)
            for _ in 0..<(relaxed ? 3 : 1) {
                run(w, 250, Vec2(x: 560, y: 110))
                XCTAssertEqual(w.cause, .aircraft)
                XCTAssertEqual(w.rewind(), relaxed)
            }
        }
    }
}

extension FlightWorldTests {
    func testASecondPassAndTheDelayedCopyDoNotRingAgain() {
        var city = quietCity()
        city.echoTicks = 180
        city.echoLimit = 1
        let chimney = Vec2(x: 600, y: 110)
        city.houses.append(House(id: 1, position: chimney, radius: 64))
        let world = FlightWorld(city: city)
        var events = run(world, 30, chimney)
        events += run(world, 80, Vec2(x: 800, y: 110))
        events += run(world, 50, chimney)
        events += run(world, 150, Vec2(x: 600, y: 1150))
        XCTAssertEqual(world.phase, .playing)
        XCTAssertEqual(world.delivered, [1])
        XCTAssertEqual(events.filter { $0 == .delivery(1) }.count, 1)
        XCTAssertEqual(events.filter { $0 == .copy }.count, 1)
        XCTAssertEqual(world.echoes, [world.path[world.tickIndex - city.echoTicks]])
        XCTAssertEqual(world.velocity.length, city.speed * 1.003, accuracy: 1e-6)
    }

    func testEaveRequiresASufficientlyFastTangentPass() {
        let roof = City.all[0].houses[0]
        let origin = roof.eave + roof.normal * 24
        let tangent = FlightSegment(start: origin, end: origin + roof.tangent * 3, lower: 0, upper: 1)
        let slow = FlightSegment(start: origin, end: origin + roof.tangent * 2, lower: 0, upper: 1)
        let perpendicular = FlightSegment(start: origin, end: origin + roof.normal * 3, lower: 0, upper: 1)
        XCTAssertTrue(tangent.touchesEave(roof, until: 1))
        XCTAssertFalse(slow.touchesEave(roof, until: 1))
        XCTAssertFalse(perpendicular.touchesEave(roof, until: 1))
    }

    func testRewindRemovesFutureSnowAndRestoresTheFirstEchoPhase() {
        var city = City.all[0]
        city.airways = [Airway(.jet, at: 48, right: true, from: 350, to: 350)]
        let world = FlightWorld(city: city)
        let first = city.houses[0].position
        let before = run(world, 150, first)
        XCTAssertEqual(world.cause, .aircraft)
        XCTAssertTrue(before.contains(.roof(city.houses[0].eave)))
        XCTAssertFalse(before.contains(.delivery(0)), "The sleigh has not reached the first roof yet")
        XCTAssertTrue(world.rewind())
        XCTAssertEqual(world.tickIndex, 0)
        XCTAssertTrue(world.delivered.isEmpty)
        XCTAssertTrue(world.eaveHits.isEmpty)
        XCTAssertTrue(world.echoes.isEmpty)
        XCTAssertTrue(world.dangerousEchoes.isEmpty)
        XCTAssertEqual(run(world, 65, first).filter { $0 == .roof(city.houses[0].eave) }.count, 1)
        XCTAssertEqual(world.velocity.length, city.speed, accuracy: 1e-6)
    }

    func testStarExpiresWhileFingerIsUpInStandardFlight() {
        var city = quietCity()
        city.starTick = 36
        city.starPosition = Vec2(x: 840, y: 110)
        let world = FlightWorld(city: city)
        run(world, 36, right)
        XCTAssertNil(world.star)
        run(world, 1, nil)
        XCTAssertEqual(world.star, city.starPosition)
        run(world, 239, nil)
        XCTAssertEqual(world.star, city.starPosition)
        run(world, 1, nil)
        XCTAssertNil(world.star)
        XCTAssertFalse(run(world, 60, right).contains(.star))
    }

    private func treatCity() -> City {
        City(2, "tll", "Test", "Тест", "", "", echoes: 0, every: 270,
             start: (200, 200), houses: [(800, 200), (850, 800), (150, 800), (200, 1350)],
             towers: [], airways: [], star: nil)
    }

    func testMilkCoversOverlappingHazardsOnceAndRewindsWithTheRoute() throws {
        var city = treatCity()
        // The first two catch the rear of the team after it picks up milk.
        // The third arrives late enough for a rewind to restore the charge.
        let jet = Airway(.jet, at: 56, right: true, from: 200, to: 200)
        city.airways = [jet, jet, Airway(.jet, at: 160, right: true, from: 200, to: 200)]
        let w = FlightWorld(city: city)
        let target = city.houses[0].position
        // Hover instead of holding the chimney. A held target starts a
        // flyby that deliberately avoids the oncoming jets in this test.
        let events = run(w, 135, target) + run(w, 45, nil)
        XCTAssertEqual(events.filter { $0 == .pickup(.milk) }.count, 1)
        XCTAssertEqual(events.filter { $0 == .used(.milk) }.count, 1)
        XCTAssertTrue(w.protected)
        XCTAssertEqual(w.phase, .playing)
        XCTAssertEqual(w.treats.milk, .spent)
        XCTAssertTrue(run(w, 160, nil).contains(.crash))
        XCTAssertEqual(w.cause, .aircraft)
        XCTAssertTrue(w.rewind())
        XCTAssertEqual(w.treats.milk, .held)
        let again = run(w, 135 - w.tickIndex, target) + run(w, 45, nil)
        XCTAssertTrue(again.contains(.used(.milk)))
        #if DEBUG
        let replay = try XCTUnwrap(w.replay.playback())
        XCTAssertEqual(w.treats, replay.treats)
        XCTAssertEqual(w.path, replay.path)
        #endif
    }

    func testGingerbreadOnlyRescuesAnAimedNearMissOnce() throws {
        let city = treatCity()
        let w = FlightWorld(city: city)
        let spot = try XCTUnwrap(w.treatSpots.first { $0.kind == .gingerbread })
        run(w, 150, city.houses[0].position)
        run(w, 150, city.houses[1].position)
        XCTAssertTrue(run(w, 100, spot.position).contains(.pickup(.gingerbread)))
        let offTarget = city.houses[2].position + Vec2(x: 0, y: 90)
        let events = run(w, 190, offTarget)
        XCTAssertEqual(events.filter { $0 == .used(.gingerbread) }.count, 1)
        XCTAssertEqual(events.filter { $0 == .delivery(2) }.count, 1)
        XCTAssertGreaterThan(w.santaPosition.distance(to: city.houses[2].position), 64)
        XCTAssertLessThanOrEqual(w.santaPosition.distance(to: city.houses[2].position), 118)
        XCTAssertEqual(w.treats.gingerbread, .spent)
        run(w, 160, city.houses[3].position + Vec2(x: 90, y: 0))
        XCTAssertEqual(w.delivered, [0, 1, 2])
        XCTAssertEqual(w.phase, .playing)
    }

    func testTreatsAreReachableAndKeepAllAccurateRoutesIntact() throws {
        for city in City.all.flatMap({ [$0, $0.wrist] }) {
            let w = FlightWorld(city: city)
            XCTAssertEqual(w.treatSpots.count, city.number == 1 ? 1 : 2, city.id)
            for spot in w.treatSpots {
                XCTAssertTrue(City.movementBounds.contains(spot.position))
                XCTAssertTrue(city.houses.allSatisfy { spot.position.distance(to: $0.position) > 132 })
                XCTAssertTrue(city.landmarks.allSatisfy { spot.position.distance(to: $0.position) > $0.radius + 85 })
            }
            for house in city.houses {
                while w.phase == .playing && (house == city.houses.last || w.player.distance(to: house.position) > 18) && w.tickIndex < 2000 {
                    w.step(dt: dt, target: house.position)
                }
            }
            XCTAssertEqual(w.phase, .won, city.id)
            XCTAssertEqual(w.treats.gingerbread, .held, city.id)
            XCTAssertEqual(w.treats.milk, city.number == 1 ? .available : .held, city.id)
            if !city.miniature {
                let frame = WristFrame(world: w, paused: false, run: 10, sequence: 7)
                XCTAssertEqual(try XCTUnwrap(WristFrame(data: frame.data)).treats, w.treats)
                XCTAssertLessThan(frame.data.count, 128)
            }
        }
    }
}
