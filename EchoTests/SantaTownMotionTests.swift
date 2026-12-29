import XCTest
import SpriteKit
@testable import Echo

final class SantaTownMotionTests: XCTestCase {
    private func assertFacing(_ track: TownTrack, at t: Double, file: StaticString = #filePath, line: UInt = #line) {
        let pose = track.pose(at: t)
        let forward = Vec2(x: cos(pose.heading), y: sin(pose.heading))
        let movement = track.pose(at: t + 0.00001).point - track.pose(at: t - 0.00001).point
        XCTAssertLessThan(forward.distance(to: movement.normalized()), 0.001, file: file, line: line)
    }

    @MainActor
    func testSpriteFacesForwardBeforeFadeAndAfterLoop() throws {
        let origin = Vec2(x: 8, y: 13)
        for step in [Vec2(x: 30, y: 0), Vec2(x: 0, y: 50), Vec2(x: -30, y: 0), Vec2(x: 0, y: -50)] {
            let track = try XCTUnwrap(TownTrack([origin, origin, origin + step, origin + step]))
            let actor = SKNode()
            _ = track.action(on: actor, duration: 3)
            XCTAssertEqual(actor.position, origin.cg)
            XCTAssertEqual(cos(actor.zRotation), step.normalized().x, accuracy: 0.00001)
            XCTAssertEqual(sin(actor.zRotation), step.normalized().y, accuracy: 0.00001)
            XCTAssertEqual(track.pose(at: 1).point, origin + step)
            assertFacing(track, at: 1)
            assertFacing(track, at: 0)
        }
        XCTAssertNil(TownTrack([origin, origin]))
        XCTAssertNil(TownTrack(from: origin, delta: .zero, bend: 12))
    }

    @MainActor
    func testStrasbourgFerryPassesUnderTheArchOnWater() throws {
        let city = try XCTUnwrap(City.all.first { $0.id == "sxb" })
        let plan = TownLayout.plan(city)
        let bridge = try XCTUnwrap(plan.bridge)
        let tower = try XCTUnwrap(city.landmarks.first)
        XCTAssertEqual(bridge.roof, tower.position)
        let arch = bridge.waterline - Vec2(x: bridge.archOffset, y: 0)
        let route = try XCTUnwrap(plan.boatTrips.prefix(2).first { $0.contains(arch) })
        let track = try XCTUnwrap(TownTrack(route))
        XCTAssertLessThan(route[0].y, arch.y - 60)
        XCTAssertGreaterThan(try XCTUnwrap(route.last).y, arch.y + 60)
        for sample in 0...200 {
            let pose = track.pose(at: Double(sample) / 200)
            XCTAssertTrue(plan.water.contains(pose.point.cg))
            if abs(pose.point.y - arch.y) < 16 {
                XCTAssertEqual(pose.point.x, arch.x, accuracy: 4)
                XCTAssertGreaterThan(sin(pose.heading), 0.94)
            }
        }
    }

    @MainActor
    func testHeadlightsAndBowsFollowRoadsAndCanalsInBothDirections() throws {
        for city in City.all {
            let plan = TownLayout.plan(city)
            for route in plan.trips + plan.footpaths + plan.boatTrips {
                let out = try XCTUnwrap(TownTrack(route))
                let back = try XCTUnwrap(TownTrack(Array(route.reversed())))
                for i in 0...12 {
                    let t = Double(i) / 12
                    assertFacing(out, at: t)
                    assertFacing(back, at: 1 - t)
                    let a = out.pose(at: t), b = back.pose(at: 1 - t)
                    XCTAssertLessThan(a.point.distance(to: b.point), 0.00001, city.id)
                    XCTAssertEqual(cos(a.heading - b.heading), -1, accuracy: 0.00001, city.id)
                }
            }
        }
    }

    @MainActor
    func testAllDistrictsKeepBuildingsAndStreetFurnitureOnLand() {
        let dry: Set<String> = ["tll", "edi", "bcn", "jer"]
        var checked = 0
        for city in City.all {
            let plan = TownLayout.plan(city)
            XCTAssertEqual(plan.water.isEmpty, dry.contains(city.id), city.id)
            XCTAssertFalse(plan.streets.isEmpty, city.id)
            if dry.contains(city.id) {
                XCTAssertTrue(plan.boatTrips.isEmpty, city.id)
                XCTAssertTrue(plan.bridges.isEmpty, city.id)
                XCTAssertNil(plan.crossing, city.id)
            }
            for house in city.houses {
                checked += 1
                let base = house.position - Vec2(x: 0, y: 15)
                XCTAssertTrue(plan.shore.dry(base, radius: 96), "\(city.id) #\(house.id)")
            }
            for lot in plan.lots {
                XCTAssertTrue(plan.shore.dry(lot.center, radius: lot.size * 0.71), city.id)
            }
            for lamp in plan.lamps {
                XCTAssertTrue(plan.shore.dry(lamp.point, radius: 17), city.id)
                if let reflection = lamp.reflection {
                    XCTAssertTrue(plan.water.contains(reflection.cg, using: .evenOdd), city.id)
                }
            }
            for (a, b) in plan.garlands {
                for i in 0...10 {
                    XCTAssertTrue(plan.shore.dry(a.lerp(b, Double(i) / 10), radius: 7), city.id)
                }
            }
        }
        XCTAssertEqual(checked, 294)
    }

    @MainActor
    func testEveryDeckReachesBothBanksAndStrasbourgHasFourBranches() throws {
        let featured: Set<String> = ["rov", "lon", "ams", "sxb", "prg", "luz", "ven", "nyc"]
        for city in City.all {
            let plan = TownLayout.plan(city)
            XCTAssertEqual(plan.crossing != nil, featured.contains(city.id), city.id)
            for lane in plan.bridges + [plan.crossing].compactMap({ $0 }) {
                let start = try XCTUnwrap(lane.points.first), end = try XCTUnwrap(lane.points.last)
                XCTAssertTrue(plan.shore.dry(start, radius: 13.9), city.id)
                XCTAssertTrue(plan.shore.dry(end, radius: 13.9), city.id)
                var branches = 0, wet = false
                for (a, b) in zip(lane.points, lane.points.dropFirst()) {
                    let count = max(1, Int(ceil(a.distance(to: b))))
                    for i in 1...count {
                        let q = a.lerp(b, Double(i) / Double(count))
                        let next = plan.water.contains(q.cg, using: .evenOdd)
                        if next && !wet { branches += 1 }
                        wet = next
                    }
                }
                XCTAssertGreaterThan(branches, 0, city.id)
                if city.id == "sxb", lane.points == plan.crossing?.points {
                    XCTAssertEqual(branches, 4)
                }
            }
        }
    }

    @MainActor
    func testAnimatedTracksStayOnTheirSideOfTheQuay() throws {
        for city in City.all {
            let plan = TownLayout.plan(city)
            for route in plan.trips + plan.footpaths {
                let track = try XCTUnwrap(TownTrack(route))
                for i in 0...40 {
                    let pose = track.pose(at: Double(i) / 40)
                    XCTAssertTrue(plan.shore.dry(pose.point, radius: 27), city.id)
                }
            }
            for (index, route) in plan.boatTrips.enumerated() {
                let track = try XCTUnwrap(TownTrack(route))
                let halfBeam = city.id == "sxb" && index == 0 ? 6.0 : 11.0
                for i in 0...160 {
                    let pose = track.pose(at: Double(i) / 160)
                    let side = Vec2(x: -sin(pose.heading), y: cos(pose.heading)) * halfBeam
                    for sample in [pose.point, pose.point - side, pose.point + side] {
                        XCTAssertTrue(plan.water.contains(sample.cg, using: .evenOdd), city.id)
                    }
                }
            }
        }
    }

    func testFinaleGondolasKeepTheirQuadraticArcs() throws {
        let origin = Vec2(x: 120, y: 135)
        for (delta, bend) in [(Vec2(x: 210, y: 75), -31.0), (Vec2(x: -203, y: -46), -42.0)] {
            let path = try XCTUnwrap(TownTrack(from: origin, delta: delta, bend: bend))
            let normal = Vec2(x: -delta.y, y: delta.x).normalized()
            let middle = origin + delta * 0.5 + normal * (bend * 0.5)
            XCTAssertLessThan(path.pose(at: 0.5).point.distance(to: middle), 0.00001)
            for i in 0...20 { assertFacing(path, at: Double(i) / 20) }
        }
    }
}
