import Foundation

/// Canonical, lower-left coordinates shared by the phone, tablet and watch.
/// Camera transforms and safe areas never change the catalog.
struct City: Identifiable, Equatable, Sendable {
    static let bounds = AABB(x: 0, y: 0, width: 1_000, height: 1_500)
    static let movementBounds = bounds.expanded(-52)
    static let catalogRevision = 3
    static let rulesVersion = 5

    let number: Int
    let id: String
    let name: String
    let russianName: String
    let country: String
    let russianCountry: String
    let warm: Bool
    let seed: UInt64
    let arrival: Vec2
    var houses: [House]
    var landmarks: [Landmark]
    var airways: [Airway]
    var echoTicks: Int
    var echoLimit: Int
    var starPosition: Vec2?
    var starTick: Int?
    var speed = 260.0
    private(set) var clockRate = 1.0
    private(set) var miniature = false
    var echoInterval: Double { Double(echoTicks) / 60 / clockRate }

    #if DEBUG
    var route: [Vec2] { houses.map(\.position) }
    #endif

    /// Limit only the standalone game. Remote always shows the full iPhone city.
    var wrist: City {
        guard !miniature else { return self }
        var result = self
        result.miniature = true
        result.clockRate = 1
        result.houses = Array(houses.prefix(min(7, (houses.count + 1) / 2 + 1)))
        result.echoLimit = min(2, echoLimit)
        result.airways = []
        result.starPosition = nil
        result.starTick = nil
        return result
    }

    /// The visit index counts completed cities, so a checkpoint retains its pace.
    static let citiesPerNightLevel = 3
    static func nightLevel(at depth: Int) -> Int {
        max(0, depth) / citiesPerNightLevel + 1
    }

    /// Increase the tempo in small steps at first. Even at the cap every
    /// route has a clean line using either 30 Hz or 60 Hz steering.
    private static let nightSpeeds = [100, 103, 106, 110, 115, 120, 126, 133, 141, 147]
    static func nightSpeedPercent(at depth: Int) -> Int {
        nightSpeeds[min(nightSpeeds.count - 1, nightLevel(at: depth) - 1)]
    }

    /// Every player gets the same permutation. Series identity never alters the route.
    static func endless(seed _: UInt64 = 0, depth: Int) -> City {
        let i = max(0, depth)
        let index: Int
        if i < all.count {
            index = i / 5 * 5 + [0, 2, 1, 4, 3][i % 5]
        } else {
            let step = i - all.count
            index = 20 + (step % 10 + 3 * (step / 10 % 10)) % 10
        }
        var city = all[index]
        city.clockRate = Double(nightSpeedPercent(at: i)) / 100
        return city
    }

    typealias Point = (Int, Int)
    typealias Triple = (Int, Int, Int)

    init(_ number: Int, _ id: String, _ name: String, _ russianName: String,
         _ country: String, _ russianCountry: String, echoes: Int, every: Int,
         start: Point, houses: [Point], towers: [Triple], airways: [Airway], star: Triple?) {
        self.number = number
        self.id = id
        self.name = name
        self.russianName = russianName
        self.country = country
        self.russianCountry = russianCountry
        warm = (19...24).contains(number) || number == 30
        seed = 0x53414E5441 &* UInt64(number)
        echoTicks = every
        echoLimit = echoes
        arrival = Vec2(x: Double(start.0), y: Double(start.1))
        self.houses = houses.enumerated().map { index, point in
            House(id: index, position: Vec2(x: Double(point.0), y: Double(point.1)), radius: 64)
        }
        landmarks = towers.enumerated().map { index, site in
            let stem = String(format: "city%02d", number) + (index == 0 ? "a" : "b")
            return Landmark(id: stem, name: id + ".tower\(index + 1)",
                            position: Vec2(x: Double(site.0), y: Double(site.1)), radius: Double(site.2))
        }
        self.airways = airways
        starPosition = star.map { Vec2(x: Double($0.0), y: Double($0.1)) }
        starTick = star?.2
    }
}

struct House: Identifiable, Equatable, Sendable {
    let id: Int
    let position: Vec2
    let radius: Double

    /// Eave anchors refer to the lip of the roof, not the chimney or collision zone.
    var eave: Vec2 { position + Vec2(x: id.isMultiple(of: 2) ? 58 : -58, y: -66) }
    var tangent: Vec2 { Vec2(x: 0.8, y: id.isMultiple(of: 2) ? -0.6 : 0.6) }
    var eaveSegment: (Vec2, Vec2) { (eave - tangent * 28, eave + tangent * 28) }
    var normal: Vec2 { Vec2(x: tangent.y, y: -tangent.x) }
}

struct Landmark: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let position: Vec2
    let radius: Double
}

enum FlightTreat: String, CaseIterable, Sendable {
    case milk, gingerbread
}

struct TreatSpot: Equatable, Sendable {
    let kind: FlightTreat
    let position: Vec2
    let after: Int
}

extension City {
    /// Place treats along the existing route, outside the houses, clock,
    /// spires and star. The phone and watch use the same route recipe.
    var treatSpots: [TreatSpot] {
        guard houses.count >= 4 else { return [] }
        var spots = [TreatSpot]()
        func place(_ kind: FlightTreat, from first: Int) {
            for leg in first..<houses.count {
                let start = leg == 0 ? arrival : houses[leg - 1].position
                let end = houses[leg].position
                let dir = (end - start).normalized()
                let normal = Vec2(x: -dir.y, y: dir.x)
                for t in [0.5, 0.38, 0.62, 0.27, 0.73] {
                    for offset in [16.0, -16, 0, 35, -35] {
                        let point = start.lerp(end, t) + normal * offset
                        guard Self.movementBounds.contains(point),
                              point.distance(to: arrival) > 130,
                              houses.allSatisfy({ point.distance(to: $0.position) > 132 }),
                              landmarks.allSatisfy({ point.distance(to: $0.position) > $0.radius + 85 }),
                              starPosition.map({ point.distance(to: $0) > 126 }) ?? true,
                              spots.allSatisfy({ point.distance(to: $0.position) > 165 }) else { continue }
                        spots.append(TreatSpot(kind: kind, position: point, after: max(0, leg - 1)))
                        return
                    }
                }
            }
        }
        // Leave the introductory encounter and rewind lesson in Rovaniemi intact.
        if number > 1 { place(.milk, from: 0) }
        place(.gingerbread, from: number == 1 ? 1 : max(2, houses.count / 3))
        return spots
    }
}
