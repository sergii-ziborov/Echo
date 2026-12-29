import XCTest
import SpriteKit
@testable import Echo

final class SantaSleighTests: XCTestCase {
    @MainActor
    func testSackStaysAtSeatAndRewindRestoresItsSize() {
        let hull = SKSpriteNode(texture: FlightFrames.chassis[9][0])
        hull.size = CGSize(width: 107, height: 107)
        let cargo = SleighCargo(on: hull)
        let seat = cargo.sack.position
        for total in [4, 9, 15] {
            var lastHeight = CGFloat.infinity
            for count in 0...total {
                cargo.update(delivered: count, total: total, animated: false)
                XCTAssertLessThan(cargo.sack.yScale, lastHeight)
                XCTAssertEqual(cargo.sack.position, seat)
                XCTAssertEqual(cargo.sack.isHidden, count == total)
                lastHeight = cargo.sack.yScale
            }
            cargo.update(delivered: 1, total: total, animated: true)
            XCTAssertFalse(cargo.sack.isHidden)
            XCTAssertFalse(cargo.sack.hasActions())
            let previous = cargo.sack.yScale
            cargo.update(delivered: 2, total: total, animated: true)
            XCTAssertTrue(cargo.sack.hasActions())
            cargo.update(delivered: 1, total: total, animated: true)
            XCTAssertEqual(cargo.sack.yScale, previous)
            XCTAssertFalse(cargo.sack.hasActions())
            cargo.update(delivered: 0, total: total, animated: false)
            XCTAssertEqual(cargo.sack.yScale, 1)
        }
    }

    @MainActor
    func testNineDeerTwoFlexibleTracesAndCompleteSheets() throws {
        let team = SleighTeam()
        XCTAssertEqual(team.deer.count, 9)
        for (name, side, rows) in [("flightDriver", 192, 10), ("flightCargo", 192, 1),
                                   ("flightChassis", 192, 1), ("flightDeer", 96, 12),
                                   ("flightLeader", 96, 12)] {
            let image = try XCTUnwrap(UIImage(named: name)?.cgImage, name)
            XCTAssertEqual(image.width, side * 19)
            XCTAssertEqual(image.height, side * rows)
        }
        var rig = FlightHarness(departure: 0)
        var strides = Set<ObjectIdentifier>()
        var santa = Set<ObjectIdentifier>()
        for tick in 0..<150 {
            rig.advance(by: Vec2(x: 4.3, y: 0))
            team.pose(rig, reduced: false)
            strides.insert(ObjectIdentifier(try XCTUnwrap(team.deer[0].texture)))
            santa.insert(ObjectIdentifier(try XCTUnwrap(team.driver.texture)))
            if tick == 0 {
                var moves = 0, arcs = 0
                team.traces.path?.applyWithBlock { ptr in
                    if ptr.pointee.type == .moveToPoint { moves += 1 }
                    if ptr.pointee.type == .addQuadCurveToPoint { arcs += 1 }
                }
                XCTAssertEqual(moves, 2)
                XCTAssertEqual(arcs, 10)
            }
        }
        XCTAssertEqual(strides.count, 12)
        XCTAssertEqual(santa.count, 10)
    }

    @MainActor
    func testLeaderStaysAtTheHitPointAndTheSleighFollowsDuringTurns() {
        let team = SleighTeam()
        let echo = SleighTeam(ghost: true)
        XCTAssertEqual(echo.deer.count, 9)
        XCTAssertLessThan(echo.root.xScale, team.root.xScale)
        XCTAssertGreaterThan(echo.deer[FlightHarness.leader].alpha, echo.deer[0].alpha)
        XCTAssertNil(echo.cargo)
        var echoRig = FlightHarness(departure: 0, scale: FlightHarness.echoScale)
        var rig = FlightHarness(departure: 0)
        for t in 0..<105 {
            let heading = Double(t) * 0.047
            let motion = Vec2(x: 4 * cos(heading), y: 4 * sin(heading))
            rig.advance(by: motion)
            echoRig.advance(by: motion)
            team.pose(rig, reduced: false)
            let reduced = t.isMultiple(of: 2)
            echo.pose(echoRig, reduced: reduced)
            XCTAssertEqual(team.deer[FlightHarness.leader].position, .zero)
            XCTAssertEqual(team.shell.position.x, rig.seat.x, accuracy: 0.0001)
            XCTAssertEqual(team.shell.position.y, rig.seat.y, accuracy: 0.0001)
            XCTAssertEqual(echo.deer[FlightHarness.leader].position, .zero)
            let poses = echoRig.runners(phase: reduced ? 0 : echoRig.phase, reduced: reduced)
            for (animal, runner) in zip(echo.deer, poses) {
                XCTAssertEqual(animal.position.x, runner.center.x, accuracy: 0.0001)
                XCTAssertEqual(animal.position.y, runner.center.y, accuracy: 0.0001)
            }
            XCTAssertEqual(echo.shell.position.x * echo.root.xScale, echoRig.seatOffset.x, accuracy: 0.0001)
            XCTAssertEqual(echo.shell.position.y * echo.root.yScale, echoRig.seatOffset.y, accuracy: 0.0001)
            var arcs = 0
            echo.traces.path?.applyWithBlock { ptr in
                if ptr.pointee.type == .addQuadCurveToPoint { arcs += 1 }
            }
            XCTAssertEqual(arcs, 10)
        }
    }

    @MainActor
    func testVerticalPassDoesNotSwapPairsAndTheSackStaysInTheSeat() throws {
        let team = SleighTeam()
        let cargo = try XCTUnwrap(team.cargo)
        for i in 0...36 {
            let heading = Double(i) * .pi / 18
            let rig = FlightHarness(departure: heading)
            team.pose(rig, reduced: true)
            let delta = CGPoint(x: team.deer[0].position.x - team.deer[1].position.x,
                                y: team.deer[0].position.y - team.deer[1].position.y)
            XCTAssertGreaterThan(-sin(heading) * delta.x + cos(heading) * delta.y, 40)
            XCTAssertEqual(team.root.xScale, 1)
            let pin = cargo.sack.position
            for count in 0...9 {
                cargo.update(delivered: count, total: 9, animated: false)
                XCTAssertEqual(cargo.sack.position, pin)
                let mouth = cargo.mouth(in: team.root)
                XCTAssertTrue(mouth.x.isFinite && mouth.y.isFinite)
            }
        }
    }
}
