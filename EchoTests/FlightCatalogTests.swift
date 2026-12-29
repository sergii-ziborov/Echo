import XCTest
@testable import Echo

final class FlightCatalogTests: XCTestCase {
    func testCanonicalCityData() {
        let cities = City.all
        XCTAssertEqual(cities.count, 30)
        XCTAssertEqual(Set(cities.map(\.id)), Set(RouteFixtures.expected.keys))
        XCTAssertEqual(cities.flatMap(\.houses).count, 294)
        XCTAssertEqual(cities.flatMap(\.landmarks).count, 23)
        XCTAssertEqual(cities.flatMap(\.airways).count, 34)
        XCTAssertEqual(cities.compactMap(\.starPosition).count, 20)
        for (i, city) in cities.enumerated() {
            XCTAssertEqual(city.number, i + 1)
            XCTAssertEqual(city.houses.map(\.id), Array(city.houses.indices))
            let points = [city.arrival] + city.houses.map(\.position)
            for (j, p) in points.enumerated() {
                XCTAssertTrue(City.movementBounds.contains(p), city.id)
                XCTAssertTrue(points.prefix(j).allSatisfy { $0.distance(to: p) >= 160 }, city.id)
            }
            XCTAssertTrue(city.houses.allSatisfy { $0.radius == 64 })
            XCTAssertEqual(city.wrist.houses.count, min(7, (city.houses.count + 1) / 2 + 1))
            XCTAssertEqual(city.wrist, city.wrist.wrist)
            XCTAssertEqual(city.wrist.echoLimit, min(2, city.echoLimit))
            XCTAssertEqual(city.wrist.echoTicks, city.echoTicks)
            XCTAssertEqual(city.wrist.landmarks, city.landmarks)
            XCTAssertTrue(city.wrist.airways.isEmpty)
            XCTAssertNil(city.wrist.starPosition)
        }
    }

    private func fly(_ city: City, relaxed: Bool = false, via: Int? = nil,
                     finish: Int, pickup: Int? = nil) throws {
        let world = FlightWorld(city: city, relaxed: relaxed)
        var targets = city.houses.map(\.position)
        if let via { targets.insert(try XCTUnwrap(city.starPosition), at: via) }
        var deliveries: [Int] = [], copies: [Int] = [], stars: [Int] = [], wins = 0
        for target in targets {
            while world.phase == .playing && (target == city.houses.last?.position || world.player.distance(to: target) > 18) && world.tickIndex <= finish {
                let previous = world.tickIndex
                let events = world.step(dt: 1.0 / 60, target: target)
                guard world.tickIndex > previous else { XCTFail("Frozen: \(city.id)"); return }
                for event in events {
                    switch event {
                    case .delivery(let id):
                        deliveries.append(world.tickIndex)
                        let house = city.houses[id]
                        XCTAssertLessThanOrEqual(world.santaPosition.distance(to: house.position),
                                                 house.radius + 0.001, city.id)
                    case .star: stars.append(world.tickIndex)
                    case .copy: copies.append(world.tickIndex)
                    case .won: wins += 1
                    default: break
                    }
                }
                if relaxed { XCTAssertFalse(world.aircraft.contains { $0.kind == .jet }) }
            }
        }
        let detail = "\(city.id) relaxed=\(relaxed) wrist=\(city.miniature) detour=\(via != nil)"
        XCTAssertEqual(world.tickIndex, finish, detail)
        XCTAssertEqual(world.phase, .won, detail)
        XCTAssertEqual(wins, 1, detail)
        XCTAssertEqual(stars, pickup.map { [$0] } ?? [], detail)
        XCTAssertEqual(world.delivered.count, city.houses.count, detail)
        XCTAssertEqual(deliveries.count, city.houses.count, detail)
        XCTAssertEqual(deliveries.last, finish, detail)
        XCTAssertEqual(copies, (1...city.echoLimit).map { $0 * city.echoTicks }.filter { $0 <= finish }, detail)
        XCTAssertEqual(world.rewinds, 0)
        XCTAssertTrue(world.step(dt: 0.1, target: .zero).isEmpty)
        XCTAssertEqual(world.tickIndex, finish)
        if city.id == "rov" && !city.miniature {
            XCTAssertEqual(deliveries, [147, 311, 418, 528, 655])
            XCTAssertEqual(world.eaveHits[0], 64)
        }
        if city.id == "nyc" && !city.miniature {
            XCTAssertEqual(copies, [252, 504, 756, 1008, 1260])
        }
    }

    func testAllThirtyNormalRelaxedWristAndTwentyStarRoutes() throws {
        for city in City.all {
            let fixture = try XCTUnwrap(RouteFixtures.expected[city.id])
            XCTAssertGreaterThanOrEqual(fixture.finish, city.echoLimit * city.echoTicks + 60)
            try fly(city, finish: fixture.finish)
            try fly(city, relaxed: true, finish: fixture.finish)
            try fly(city.wrist, finish: fixture.wrist)
            if let via = fixture.via {
                XCTAssertLessThan(via.finish, fixture.finish)
                try fly(city, via: via.after, finish: via.finish, pickup: via.pickup)
            }
        }
    }

    func testEndlessOrderAndRotatingLastTen() {
        let order = (0..<60).map { City.endless(seed: 7, depth: $0).number }
        XCTAssertEqual(order, (0..<60).map { City.endless(seed: UInt64.max, depth: $0).number })
        XCTAssertEqual(Array(order.prefix(10)), [1, 3, 2, 5, 4, 6, 8, 7, 10, 9])
        XCTAssertEqual(Set(order.prefix(30)), Set(1...30))
        XCTAssertEqual(Array(order[30..<40]), Array(21...30))
        XCTAssertEqual(Array(order[40..<50]), [24, 25, 26, 27, 28, 29, 30, 21, 22, 23])
        XCTAssertEqual(order[50], 27)
    }
}
