import Foundation

/// A headless runner linked to the same production simulation as Echo and EchoWatch.
func fly(_ city: City, relaxed: Bool = false, detour: Int? = nil) -> [String: Any] {
    let world = FlightWorld(city: city, relaxed: relaxed)
    var targets = city.houses.map(\.position)
    if let after = detour, let star = city.starPosition { targets.insert(star, at: after) }
    var pickups = [Int](), copies = [Int](), durations = [Int](), deliveries = [Int](), snow = [Int]()
    for target in targets where world.phase == .playing {
        let start = world.tickIndex
        while (target == targets.last || world.player.distance(to: target) > 18) && world.phase == .playing && world.tickIndex - start < 900 {
            let events = world.step(dt: FlightWorld.tickDuration, target: target)
            for event in events {
                switch event {
                case .delivery(let id):
                    let home = city.houses[id]
                    precondition(world.santaPosition.distance(to: home.position) <= home.radius + 0.001)
                    deliveries.append(world.tickIndex)
                case .star: pickups.append(world.tickIndex)
                case .copy: copies.append(world.tickIndex)
                case .roof: snow.append(world.tickIndex)
                default: break
                }
            }
        }
        durations.append(world.tickIndex - start)
    }
    precondition(world.phase == .won && world.delivered.count == city.houses.count,
                 "\(city.id) stopped at \(world.tickIndex) \(String(describing: world.cause))")
    precondition(pickups.count == (detour == nil ? 0 : 1))
    return ["ticks": world.tickIndex, "perTarget": durations, "copies": copies, "deliveries": deliveries,
            "star": pickups, "eaves": snow, "distance": (world.distance * 1000).rounded() / 1000]
}

var records = [[String: Any]]()
for city in City.all {
    let fixture = RouteFixtures.expected[city.id]!
    var row: [String: Any] = [
        "id": city.id, "normal": fly(city), "relaxed": fly(city, relaxed: true), "wrist": fly(city.wrist)
    ]
    if let index = fixture.via?.after {
        row["via"] = fly(city, detour: index)
        row["viaAfter"] = index
    }
    records.append(row)
}
FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: records, options: [.sortedKeys]))

// Independently verify a different delivery order through New York Harbor.
// The sleigh can light intermediate chimneys en route to its actual target.
func verifyAlternateHarborRoute() {
    let city = City.all[28]
    precondition(city.id == "nyc")
    let world = FlightWorld(city: city)
    var visited = [Int](), copies = [Int]()
    for house in [12, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 1, 13, 14, 15] {
        let target = city.houses[house - 1].position
        while world.phase == .playing && (house == 15 || world.player.distance(to: target) > 18) && world.tickIndex <= 1700 {
            let previous = world.tickIndex
            for event in world.step(dt: FlightWorld.tickDuration, target: target) {
                switch event {
                case .delivery(let id): visited.append(id + 1)
                case .copy: copies.append(world.tickIndex)
                case .star, .crash: preconditionFailure("Unexpected event on alternate NYC route")
                default: break
                }
            }
            precondition(world.tickIndex > previous)
        }
    }
    precondition(visited == [10, 3, 12, 2, 4, 5, 6, 7, 8, 9, 11, 1, 15, 13, 14])
    precondition(copies == [252, 504, 756, 1008, 1260])
    precondition(world.phase == .won && world.tickIndex == 1368 && world.rewinds == 0)
}
verifyAlternateHarborRoute()
