import XCTest
@testable import Echo

final class SantaHarnessTests: XCTestCase {
    private func step(_ heading: Double, length: Double = 4.33) -> Vec2 {
        Vec2(x: cos(heading), y: sin(heading)) * length
    }

    private func assertSamePose(_ a: FlightHarness, _ b: FlightHarness,
                                file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.tick, b.tick, file: file, line: line)
        XCTAssertEqual(a.heading, b.heading, file: file, line: line)
        XCTAssertEqual(a.hullCourse, b.hullCourse, file: file, line: line)
        XCTAssertEqual(a.lean, b.lean, file: file, line: line)
        XCTAssertEqual(a.bearings, b.bearings, file: file, line: line)
        XCTAssertEqual(a.phase, b.phase, file: file, line: line)
        XCTAssertEqual(a.speed, b.speed, file: file, line: line)
        XCTAssertEqual(a.bank, b.bank, file: file, line: line)
        let left = a.runners(phase: a.phase, reduced: false)
        let right = b.runners(phase: b.phase, reduced: false)
        for (x, y) in zip(left, right) {
            XCTAssertEqual(x.center, y.center, file: file, line: line)
            XCTAssertEqual(x.heading, y.heading, file: file, line: line)
            XCTAssertEqual(x.stride, y.stride, file: file, line: line)
            XCTAssertEqual(x.roll, y.roll, file: file, line: line)
        }
    }

    func testSkippedFramesRewindAndNewRouteUseOnlyRecordedTicks() {
        var path = [Vec2(x: 140, y: 236)]
        for tick in 1...120 {
            let angle = tick < 35 ? 1.2 : tick < 75 ? -2.7 : 0.4
            let delta = (45...51).contains(tick) ? .zero : step(angle)
            path.append(path[tick - 1] + delta)
        }
        var reference = [FlightHarness(departure: 1.2)]
        for i in 1..<path.count {
            var next = reference[i - 1]
            next.advance(by: path[i] - path[i - 1], near: path[i])
            reference.append(next)
        }
        var rig = reference[0]
        for tick in [1, 7, 39, 48, 48, 119, 120, 62, 0, 43] {
            let start = tick < rig.tick ? 0 : rig.tick
            var samples = 0
            rig.follow(path, through: tick) { index, seat in
                samples += 1
                XCTAssertEqual(index, start + samples)
                XCTAssertEqual(seat, reference[index].seat)
            }
            XCTAssertEqual(samples, tick - start)
            assertSamePose(rig, reference[tick])
        }
        // Branch during a turn. Even hidden inertia must rewind with the player.
        var branch = Array(path.prefix(44))
        var expected = reference[43]
        for i in 44...72 {
            branch.append(branch[i - 1] + step(-0.2))
            expected.advance(by: branch[i] - branch[i - 1], near: branch[i])
        }
        rig.follow(branch, through: 72)
        assertSamePose(rig, expected)
    }

    func testEchoTrailRewindsToTheScaledSeatOnBothDevices() {
        let path = (0...120).map { t in
            City.bounds.center + step(Double(t) / 38, length: 155)
        }
        for size in [1.0, FlightHarness.watchScale] {
            let scale = size * FlightHarness.echoScale
            var echo = FlightHarness(departure: .pi / 2, origin: path[0], scale: scale)
            var offsets = [echo.seatOffset]
            echo.follow(path, through: 120) { _, offset in offsets.append(offset) }
            XCTAssertEqual(offsets.count, path.count)
            let original = echo
            echo.follow(path, through: 54)
            XCTAssertEqual(echo.seatOffset, echo.seat * scale)
            XCTAssertEqual(echo.seatOffset, offsets[54])
            echo.follow(path, through: 120) { tick, offset in
                XCTAssertEqual(offset, offsets[tick])
            }
            assertSamePose(echo, original)
        }
    }

    func testLeaderEntersCornerBeforeEachPairAndTheDriver() {
        for sign in [-1.0, 1.0] {
            var rig = FlightHarness(departure: 0)
            for _ in 0..<30 { rig.advance(by: step(0)) }
            for _ in 0..<10 { rig.advance(by: step(sign * .pi / 2)) }
            XCTAssertGreaterThan(rig.heading * sign, rig.bearings[4] * sign + 0.45)
            XCTAssertGreaterThan(rig.bearings[4] * sign, rig.bearings[3] * sign + 0.3)
            XCTAssertEqual(rig.hullCourse, 0, accuracy: 0.04)
            for _ in 0..<10 { rig.advance(by: step(sign * .pi / 2)) }
            XCTAssertGreaterThan(rig.bank * sign, 0.25)
            XCTAssertGreaterThan(rig.bearings[3] * sign, rig.bearings[2] * sign)
            XCTAssertGreaterThan(rig.bearings[2] * sign, rig.hullCourse * sign)
            for _ in 0..<190 { rig.advance(by: step(sign * .pi / 2)) }
            XCTAssertEqual(rig.heading, sign * .pi / 2, accuracy: 0.01)
            XCTAssertEqual(rig.hullCourse, sign * .pi / 2, accuracy: 0.01)
            XCTAssertEqual(rig.bank, 0, accuracy: 0.02)
        }
    }

    func testReversalCommitsToOneSideDespitePointerJitter() {
        var rig = FlightHarness(departure: 0)
        for tick in 0..<75 {
            let previous = rig
            let before = rig.runners(phase: rig.phase, reduced: false)
            rig.advance(by: Vec2(x: -4.33, y: tick.isMultiple(of: 2) ? -0.04 : 0.04))
            let after = rig.runners(phase: rig.phase, reduced: false)
            let turn = rig.heading - previous.heading
            if tick < 15 { XCTAssertGreaterThan(turn, 0) }
            XCTAssertLessThan(abs(turn), 0.201)
            XCTAssertLessThan(rig.seat.distance(to: previous.seat), 20)
            XCTAssertLessThan(abs(rig.hullCourse - previous.hullCourse), 0.16)
            for (a, b) in zip(before, after) {
                XCTAssertLessThan(abs(a.heading - b.heading), 0.21)
                XCTAssertLessThan(a.center.distance(to: b.center), 20)
            }
        }
        XCTAssertEqual(rig.heading, .pi, accuracy: 0.01)
    }

    func testDriverBracesAtTakeoffAndBrakingAndSteersThroughReversal() {
        var rig = FlightHarness(departure: 0)
        for _ in 0..<4 { rig.advance(by: step(0)) }
        XCTAssertGreaterThan(rig.lean, 0.4)
        for _ in 0..<30 { rig.advance(by: step(0)) }
        XCTAssertEqual(rig.lean, 0, accuracy: 0.01)
        for _ in 0..<20 { rig.advance(by: step(.pi)) }
        XCTAssertGreaterThan(rig.heading, .pi * 0.95)
        XCTAssertGreaterThan(rig.bank, 0.4)
        XCTAssertLessThan(abs(rig.hullCourse), .pi / 2)
        let stoppedSeat = rig.seat
        for _ in 0..<4 { rig.advance(by: .zero) }
        XCTAssertLessThan(rig.lean, -0.4)
        for _ in 0..<60 { rig.advance(by: .zero) }
        XCTAssertEqual(rig.seat, stoppedSeat)
        for _ in 0..<200 { rig.advance(by: step(.pi)) }
        XCTAssertEqual(rig.hullCourse, .pi, accuracy: 0.015)
        XCTAssertEqual(rig.lean, 0, accuracy: 0.01)
    }

    func testLeadIsTheTouchAndContactPointOnAllCityStarts() {
        for city in City.all {
            let aim = city.houses[0].position - city.arrival
            for scale in [1.0, FlightHarness.watchScale, FlightHarness.echoScale,
                          FlightHarness.watchScale * FlightHarness.echoScale] {
                var rig = FlightHarness(departure: atan2(aim.y, aim.x), origin: city.arrival, scale: scale)
                XCTAssertTrue(City.bounds.contains(city.arrival + rig.seat * scale), city.id)
                for deer in rig.runners(phase: 0, reduced: false) {
                    XCTAssertTrue(City.bounds.contains(city.arrival + deer.center * scale), city.id)
                }
                for tick in 0..<75 {
                    rig.advance(by: step(Double(tick) * 0.095))
                    let deer = rig.runners(phase: rig.phase, reduced: tick.isMultiple(of: 2))
                    XCTAssertEqual(deer[FlightHarness.leader].center, .zero)
                }
            }
        }
    }

    func testCrossingAtanSeamUsesTheShortArc() {
        for sign in [-1.0, 1.0] {
            var rig = FlightHarness(departure: sign * (.pi - 0.06))
            for _ in 0..<65 {
                rig.advance(by: step(-sign * (.pi - 0.06)))
                for angle in rig.bearings + [rig.heading] {
                    XCTAssertLessThan(abs(angle - sign * .pi), 0.08)
                }
            }
            XCTAssertEqual(rig.heading, sign * (.pi + 0.06), accuracy: 0.001)
        }
    }

    func testTracesStaySeparatedThroughAccelerationAndHairpins() {
        var rig = FlightHarness(departure: 0)
        for tick in 0..<480 {
            let heading = Double(tick / 60) * .pi
            rig.advance(by: step(heading, length: tick % 120 < 38 ? 0 : 5.7))
            let deer = rig.runners(phase: rig.phase, reduced: false)
            XCTAssertEqual(deer.count, 9)
            var last = rig.seat
            for row in 0..<4 {
                let a = deer[row * 2].center, b = deer[row * 2 + 1].center
                let forward = step((rig.bearings[row] + rig.bearings[row + 1]) / 2, length: 1)
                let span = a - b
                // Signed width catches a bridle that flips when facing west.
                XCTAssertGreaterThan(forward.x * span.y - forward.y * span.x, 30)
                let mid = (a + b) * 0.5
                let spacing = mid.distance(to: last)
                XCTAssertGreaterThan(spacing, row == 0 ? 57 : 28)
                XCTAssertLessThan(spacing, row == 0 ? 95 : 64)
                last = mid
            }
            XCTAssertGreaterThan(deer[8].center.distance(to: last), 32)
            XCTAssertLessThan(deer[8].center.distance(to: last), 68)
            for i in 0..<8 {
                for j in (i + 1)..<9 {
                    XCTAssertGreaterThan(deer[i].center.distance(to: deer[j].center), 25)
                }
            }
        }
    }

    func testProjectedHeadingAndHighAnglesAgreeWithTheOrthographicCamera() {
        for degree in -360...360 {
            let heading = Double(degree) * .pi / 180
            let view = FlightViewAngle(heading)
            XCTAssertTrue((0...18).contains(view.column))
            // A 5° half-step in yaw spans up to ~7° near vertical on screen.
            XCTAssertLessThan(abs(view.residual), 7.1 * .pi / 180)
            let nose = view.project(1, 0, 0, scale: 1)
            let x = nose.x * view.mirror, y = nose.y
            let c = cos(view.residual), s = sin(view.residual)
            let direction = Vec2(x: x * c - y * s, y: x * s + y * c).normalized()
            XCTAssertLessThan(direction.distance(to: step(heading, length: 1)), 1e-10)
        }
        for sign in [-1.0, 1.0] {
            for shift in [-0.0001, 0.0001] {
                let view = FlightViewAngle(sign * .pi / 2 + shift)
                XCTAssertEqual(view.column, sign > 0 ? 18 : 0)
                let point = view.project(1, 0.4, 0.3, scale: 2)
                XCTAssertEqual(point.x, -sign * 0.8, accuracy: 1e-10)
                let tilt = 44 * Double.pi / 180
                XCTAssertEqual(point.y, 2 * (sign * cos(tilt) + 0.3 * sin(tilt)), accuracy: 1e-10)
            }
        }
    }
}
