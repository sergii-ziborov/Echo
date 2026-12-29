import XCTest
@testable import Echo

final class SantaWatchTests: XCTestCase {
    func testAlbumRestoresLastGoodFileAndMergesBestRecords() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = City.all[0], second = City.all[1]
        var journey = WristJourney.load(in: folder)
        XCTAssertEqual(journey.unlocked, 0)
        XCTAssertFalse(journey.record(second, distance: 8, relaxed: false, rewinds: 0))
        XCTAssertFalse(journey.record(first, distance: .nan, relaxed: false, rewinds: 0))
        XCTAssertTrue(journey.record(first, distance: 3_250, relaxed: true, rewinds: 0))
        XCTAssertTrue(journey.isOpen(second))
        XCTAssertEqual(journey.score, 0)
        XCTAssertTrue(journey.record(first, distance: 3_150, relaxed: false, rewinds: 1))
        XCTAssertEqual(journey.score, 100_000)
        XCTAssertTrue(journey.record(first, distance: 3_250, relaxed: false, rewinds: 0))
        XCTAssertEqual(journey.score, 119_674)
        XCTAssertFalse(journey.record(first, distance: 3_255, relaxed: false, rewinds: 0))
        try journey.save(in: folder)
        var other = try XCTUnwrap(WristJourney.decode(journey.payload))
        XCTAssertTrue(other.record(second, distance: 2_500, relaxed: false, rewinds: 0))
        XCTAssertTrue(other.record(first, distance: 3_101, relaxed: false, rewinds: 0))
        let prior = journey
        XCTAssertTrue(journey.merge(other))
        XCTAssertFalse(journey.merge(other))
        XCTAssertFalse(journey.merge(prior))
        XCTAssertEqual(journey.clean["rov"], 3_101)
        XCTAssertEqual(journey.unlocked, 2)
        try journey.save(in: folder)
        XCTAssertEqual(WristJourney.load(in: folder), journey)
        try Data([0]).write(to: folder.appending(path: "album.json"))
        XCTAssertEqual(WristJourney.load(in: folder), prior)
        journey.reset()
        XCTAssertFalse(journey.merge(other))
        XCTAssertTrue(other.merge(journey))
        XCTAssertEqual(other.unlocked, 0)
        try journey.save(in: folder)
        try Data([0]).write(to: folder.appending(path: "album.json"))
        XCTAssertEqual(WristJourney.load(in: folder), journey)
    }

    func testRejectsOldWatchContextAndArbitraryIDs() throws {
        let old = Data(#"{"cleared":["wrist-1","wrist-36"]}"#.utf8)
        XCTAssertNil(WristJourney.decode(["wrist.progress": old]))
        XCTAssertNil(WristJourney.decode([WristJourney.contextKey: old]))
        var record = WristJourney()
        record.record(City.all[0], distance: 720, relaxed: false, rewinds: 0)
        let bytes = try JSONEncoder().encode(record)
        let json = String(decoding: bytes, as: UTF8.self)
        for id in ["wrist-1", "tll", "bogus"] {
            let changed = json.replacingOccurrences(of: "rov", with: id)
            XCTAssertNil(WristJourney.decode([WristJourney.contextKey: Data(changed.utf8)]))
        }
    }

    func testProtocolRejectsOldPeersAndMalformedCommands() {
        let old = RemoteCommand.stick(Vec2(x: 1, y: 0)).data
        XCTAssertNil(FlightInput(data: old))
        let commands: [RemoteCommand] = [.hello(level: 0), .pause, .retry, .release, .rewind, .stick(Vec2(x: 1, y: 0))]
        for command in commands {
            let input = FlightInput(run: 0xF01, revision: 7, sequence: 382, command: command)
            XCTAssertEqual(FlightInput(data: input.data), input)
            XCTAssertNil(RemoteCommand(data: input.data))
            XCTAssertNil(FlightInput(data: input.data.dropLast()))
            XCTAssertNil(FlightInput(data: input.data + Data([0])))
            for index in 0..<4 {
                var mismatch = input.data
                mismatch[index] &+= 1
                XCTAssertNil(FlightInput(data: mismatch))
            }
        }
        XCTAssertNil(FlightInput(data: FlightInput(run: 1, sequence: 3, command: .dash).data))
    }

    func testBoundedRepliesProtectReleaseAndExpireByIdentity() {
        var window = FlightWindow(prioritySlot: true)
        XCTAssertTrue(window.reserve(1, now: 0))
        XCTAssertTrue(window.reserve(2, now: 0))
        XCTAssertFalse(window.reserve(3, now: 0))
        XCTAssertTrue(window.reserve(4, now: 0, urgent: true))
        XCTAssertFalse(window.reserve(5, now: 0, urgent: true))
        XCTAssertTrue(window.reserve(6, now: 1.01))
        window.finish(1)
        XCTAssertEqual(window.count, 1)
        window.finish(6)
        XCTAssertEqual(window.count, 0)
    }

    func testCompactFramesAcrossEveryCity() throws {
        for city in City.all {
            let world = FlightWorld(city: city)
            for target in city.houses.map(\.position) {
                for _ in 0..<500 {
                    guard world.phase == .playing, (target == city.houses.last?.position || world.player.distance(to: target) > 18) else { break }
                    world.step(dt: 1.0 / 60, target: target)
                }
                let frame = WristFrame(world: world, paused: false, run: 12, revision: 2, sequence: 555, visitIndex: 9)
                XCTAssertLessThan(frame.data.count, 128)
                let copy = try XCTUnwrap(WristFrame(data: frame.data))
                XCTAssertEqual(copy.data, frame.data)
                XCTAssertEqual(copy.cityNumber, city.number)
                XCTAssertEqual(copy.cityID, city.id)
                XCTAssertEqual(copy.visitIndex, 9)
                XCTAssertEqual(copy.tick, world.tickIndex)
                XCTAssertEqual(copy.delivered.nonzeroBitCount, world.delivered.count)
                XCTAssertEqual(copy.echoes.count, world.echoes.count)
                XCTAssertEqual(copy.planes.count, world.aircraft.count)
                XCTAssertLessThan(copy.player.distance(to: world.player), 0.1)
                XCTAssertNil(WristFrame(data: frame.data.dropLast()))
                XCTAssertNil(WristFrame(data: frame.data + Data([1])))
                var unknown = frame.data
                unknown[FlightWire.header.count + 30] = 0
                XCTAssertNil(WristFrame(data: unknown))
            }
            XCTAssertEqual(world.phase, .won, city.id)
        }
    }

    func testReceiverAllowsRewindButRejectsStaleFramesAndAttempts() {
        var receiver = WatchFrameReceiver()
        let world = FlightWorld(city: City.all[0])
        var frame = WristFrame(world: world, paused: false, run: 1, revision: 0, sequence: 1)
        frame.tick = 300
        XCTAssertTrue(receiver.receive(frame, now: 0))
        XCTAssertFalse(receiver.receive(frame, now: 0.05))
        frame.tick = 120
        frame.sequence = 2
        XCTAssertFalse(receiver.receive(frame, now: 0.1))
        frame.revision = 1
        XCTAssertTrue(receiver.receive(frame, now: 0.2))
        frame.sequence = 3
        frame.revision = 0
        XCTAssertFalse(receiver.receive(frame, now: 0.3))
        frame.run = 2
        XCTAssertTrue(receiver.receive(frame, now: 0.4))
        frame.run = 1
        frame.sequence = 30
        receiver.expire(now: 2)
        XCTAssertFalse(receiver.receive(frame, now: 2))
        XCTAssertNil(receiver.latest)
    }

    @MainActor
    func testRemoteHandshakeTimeoutReleaseAndCityChange() {
        let link = FlightPhoneLink()
        let owner = NSObject()
        let city = FlightWorld(city: City.all[0])
        var target: Vec2?
        var pauses = 0
        link.attach(owner: owner, steer: { target = $0 }, pause: { pauses += 1 }, retry: {}, rewind: {})
        link.tick(owner: owner, world: city, paused: false, at: 10)
        link.apply(FlightInput(run: 0, sequence: 1, command: .hello(level: 0)), at: 10)
        let firstRun = link.run
        func command(_ command: RemoteCommand, _ sequence: UInt64, _ time: Double, revision: UInt32 = 0) {
            link.apply(FlightInput(run: firstRun, revision: revision, sequence: sequence, command: command), at: time)
        }
        let stick = RemoteCommand.stick(Vec2(x: 0, y: 1))
        command(stick, 2, 10)
        XCTAssertNil(target, "Discovery ACK does not confirm the city")
        command(.hello(level: 2), 3, 10)
        command(stick, 4, 10)
        XCTAssertNil(target)
        command(.hello(level: 1), 5, 10)
        command(stick, 6, 10)
        XCTAssertEqual(target, city.player + Vec2(x: 0, y: RemoteSteering.reach))
        command(.release, 8, 10.05)
        command(stick, 7, 10.1)
        XCTAssertNil(target)
        command(stick, 9, 10.2)
        link.tick(owner: owner, world: city, paused: false, at: 10.9)
        XCTAssertNil(target)
        XCTAssertEqual(pauses, 1)
        command(stick, 10, 11)
        XCTAssertNil(target)
        let next = FlightWorld(city: City.all[1])
        link.tick(owner: owner, world: next, paused: false, at: 11.4)
        XCTAssertNotEqual(firstRun, link.run)
        command(stick, 11, 11.5)
        XCTAssertNil(target)
        link.detach(owner: owner)
    }
}
