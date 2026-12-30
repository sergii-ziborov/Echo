import XCTest
@testable import Echo

final class SantaBookTests: XCTestCase {
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private let suite = "santa.tests." + UUID().uuidString

    override func tearDown() {
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    @MainActor private func book() -> FlightBook {
        FlightBook(defaults: UserDefaults(suiteName: suite)!, directory: directory)
    }

    private func fly(_ request: FlightRequest) -> FlightWorld {
        let run = FlightWorld(city: request.city, relaxed: request.relaxed, endless: request.endless)
        for house in request.city.houses {
            while run.phase == .playing, (house == request.city.houses.last || run.player.distance(to: house.position) > 18), run.tickIndex < 3600 {
                run.step(dt: 1 / 60, target: house.position)
            }
        }
        XCTAssertEqual(run.phase, .won, run.city.id)
        return run
    }

    @MainActor func testAll30WithMixedDifficultiesAndLastCityReplay() throws {
        let b = book()
        XCTAssertEqual(b.completed, 0)
        XCTAssertFalse(b.nightUnlocked)
        XCTAssertThrowsError(try b.startEndless())
        XCTAssertNil(b.checkpoint)
        XCTAssertThrowsError(try b.begin(FlightRequest(city: City.all[1])))
        for city in City.all {
            let request = FlightRequest(city: city, relaxed: city.number.isMultiple(of: 2))
            try b.begin(request)
            b.presented(city, album: false)
            let world = fly(request)
            let next = try b.finish(request, world: world)
            let score = b.score
            XCTAssertEqual(next?.city.number, city.number < 30 ? city.number + 1 : nil)
            _ = try b.finish(request, world: world)
            XCTAssertEqual(b.completed, city.number)
            XCTAssertEqual(b.nightUnlocked, city.number == City.all.count)
            XCTAssertEqual(score, b.score)
            XCTAssertEqual(b.record(city)?.clean == nil, request.relaxed)
            XCTAssertEqual(book().destination, b.destination)
        }
        XCTAssertEqual(b.destination, .album("saf"))
        b.presented(City.all[29], album: true)
        XCTAssertNil(b.destination)
        XCTAssertTrue(b.complete)
        let replay = FlightRequest(city: City.all[29], replay: true)
        try b.begin(replay)
        let old = b.score
        XCTAssertNil(try b.finish(replay, world: fly(replay)))
        XCTAssertEqual(book().destination, .album("saf"))
        XCTAssertGreaterThan(b.score, old)
        XCTAssertEqual(b.completed, 30)
        XCTAssertLessThanOrEqual(b.record(replay.city)!.line.count, 97)
        XCTAssertTrue(b.medals.isSuperset(of: [.atlas, .fiveSeals, .firstLight, .express]))
        let reopened = book()
        XCTAssertTrue(reopened.nightUnlocked)
        let night = try reopened.startEndless()
        XCTAssertEqual(night.gifts, 0)
        XCTAssertEqual(night.visit, 0)
    }

    @MainActor func testUncommittedVictoryCanBeRetriedAndPendingArrivalSurvivesRestart() throws {
        let b = book()
        let request = FlightRequest(city: b.current)
        try b.begin(request)
        let run = fly(request)
        let moved = directory.appendingPathExtension("moved")
        try FileManager.default.moveItem(at: directory, to: moved)
        try Data().write(to: directory)
        XCTAssertThrowsError(try b.finish(request, world: run))
        XCTAssertEqual(b.completed, 0)
        try FileManager.default.removeItem(at: directory)
        try FileManager.default.moveItem(at: moved, to: directory)
        let next = try XCTUnwrap(b.finish(request, world: run))
        let returned = book()
        XCTAssertEqual(returned.completed, 1)
        XCTAssertEqual(returned.destination, .flight(next.city.id))
        try returned.begin(next)
        returned.presented(next.city, album: false)
        XCTAssertEqual(book().destination, .flight(next.city.id))
        try returned.abandon(next)
        XCTAssertNil(book().destination)
    }

    @MainActor func testEndlessCheckpointIsConsumedOnlyOnce() throws {
        // An older install can have a saved night before finishing Journey.
        var legacy = FlightSave()
        legacy.night = NightVisit()
        try FlightStorage(directory: directory).write(legacy)
        let initial = book()
        XCTAssertTrue(initial.nightUnlocked)
        let first = FlightRequest(night: try XCTUnwrap(initial.checkpoint))
        try initial.begin(first)
        let second = try XCTUnwrap(initial.finish(first, world: fly(first)))
        XCTAssertEqual(second.visit, 1)
        XCTAssertEqual(second.gifts, first.city.houses.count)
        let b = book()
        XCTAssertEqual(b.completed, 0)
        XCTAssertEqual(b.score, 0)
        XCTAssertEqual(try XCTUnwrap(b.checkpoint).attempt, second.id)
        try b.begin(second)
        XCTAssertNil(b.checkpoint)
        let interrupted = book()
        XCTAssertEqual(interrupted.endlessBest, second.gifts)
        XCTAssertThrowsError(try interrupted.begin(second))
        XCTAssertThrowsError(try interrupted.begin(first))
        let fresh = try interrupted.startEndless()
        XCTAssertNotEqual(fresh.series, second.series)
        let run = FlightWorld(city: fresh.city, endless: true)
        try interrupted.begin(fresh)
        for _ in 0..<200 { run.step(dt: 1 / 60, target: fresh.city.houses[0].position) }
        for _ in 0..<700 { run.step(dt: 1 / 60, target: nil) }
        XCTAssertEqual(run.phase, .crashed)
        XCTAssertFalse(run.canRewind)
        XCTAssertNil(try interrupted.finish(fresh, world: run))
        XCTAssertNil(interrupted.checkpoint)
        XCTAssertEqual(interrupted.endlessBest, max(second.gifts, run.delivered.count))
    }

    @MainActor func testMedalsSurviveAbandonmentAndIgnoreDuplicateCallbacks() throws {
        let b = book()
        XCTAssertTrue(b.medals.isEmpty)
        let request = FlightRequest(city: b.current)
        let world = FlightWorld(city: request.city)
        let first = request.city.houses[0].position
        for _ in 0..<150 { world.step(dt: 1 / 60, target: first) }
        b.recordDelivery(request, world: world)
        XCTAssertTrue(b.medals.isEmpty, "An inactive visit cannot award a medal")
        try b.begin(request)
        b.recordDelivery(request, world: world)
        b.recordDelivery(request, world: world)
        XCTAssertEqual(b.medals, [.firstLight])
        try b.abandon(request)
        XCTAssertEqual(book().medals, [.firstLight])
        XCTAssertEqual(b.completed, 0)
        XCTAssertFalse(b.nightUnlocked)
    }

    @MainActor func testLegacyScoreRestoresOnlyEarnedBadgesAndNightSpeed() throws {
        var legacy = FlightSave()
        legacy.bestNight = 49
        try FlightStorage(directory: directory).write(legacy)
        let b = book()
        XCTAssertTrue(b.nightUnlocked)
        XCTAssertEqual(b.medals, [.firstLight, .firstNight, .secondWind])
        var request = try b.startEndless()
        for i in 0..<4 {
            try b.begin(request)
            let world = fly(request)
            let next = try XCTUnwrap(b.finish(request, world: world))
            XCTAssertEqual(try b.finish(request, world: world), next)
            XCTAssertEqual(next.visit, i + 1)
            XCTAssertEqual(next.gifts, request.gifts + request.city.houses.count)
            XCTAssertEqual(next, FlightRequest(night: try XCTUnwrap(book().checkpoint)))
            XCTAssertEqual(next.city.clockRate, Double(City.nightSpeedPercent(at: i + 1)) / 100)
            request = next
        }
        XCTAssertEqual(b.completed, 0)
        XCTAssertEqual(b.score, 0)
        XCTAssertFalse(b.medals.contains(.atlas))
        XCTAssertEqual(FlightMedal.night(score: 50).subtracting(FlightMedal.night(score: 49)), [.fifty])
        XCTAssertEqual(FlightMedal.night(score: 100).subtracting(FlightMedal.night(score: 99)), [.century])
        let total = City.all.reduce(0) { $0 + $1.houses.count }
        XCTAssertFalse(FlightMedal.night(score: total - 1).contains(.polarCircle))
        XCTAssertTrue(FlightMedal.night(score: total).contains(.polarCircle))
    }

    @MainActor func testStarDeliveryAndEarnedAccessSurviveJourneyReset() throws {
        var save = FlightSave()
        for city in City.all { save.records[city.id] = CityRecord(normal: 2400, clean: 2400) }
        try FlightStorage(directory: directory).write(save)
        let b = book()
        let city = try XCTUnwrap(City.all.first { $0.id == "nyc" })
        let request = FlightRequest(city: city, replay: true)
        try b.begin(request)
        let world = FlightWorld(city: city)
        var goals = city.houses.map(\.position)
        goals.insert(try XCTUnwrap(city.starPosition), at: 7)
        for goal in goals {
            while world.phase == .playing, world.tickIndex < 2000,
                  goal == goals.last || world.player.distance(to: goal) > 18 {
                world.step(dt: 1 / 60, target: goal)
            }
        }
        XCTAssertEqual(world.phase, .won)
        XCTAssertTrue(world.deliveredWithStar)
        try b.finish(request, world: world)
        XCTAssertTrue(b.medals.isSuperset(of: [.fiveSeals, .atlas, .starlight]))
        let medals = b.medals
        b.resetJourney()
        XCTAssertEqual(book().completed, 0)
        XCTAssertTrue(book().nightUnlocked)
        XCTAssertEqual(book().medals, medals)
    }

    @MainActor func testMigrationPreservesEchoWithoutUnlockingOrReadingSalesState() throws {
        let old = UserDefaults(suiteName: suite)!
        let stars = try XCTUnwrap(Data(base64Encoded: Self.starsFixture))
        let wrist = Data(#"{"cleared":["wrist-1","wrist-2"],"bestTimes":{"wrist-1":3}}"#.utf8)
        old.set(stars, forKey: "echo.progress.stars")
        old.set(wrist, forKey: "echo.progress.wrist.v1")
        old.set(Data(#"{"bestDepth":11,"current":{"depth":12}}"#.utf8), forKey: "echo.progress.endless.v1")
        old.set(Data([255]), forKey: "echo.progress.inventory")
        old.set(false, forKey: "echo.settings.sound")
        old.set(false, forKey: "echo.settings.haptics")
        old.set(0.42, forKey: "echo.settings.soundVolume")
        old.set("ru", forKey: "echo.settings.language.v1")
        old.set(true, forKey: "echo.purchase.removeAds")
        old.set(77, forKey: "echo.ads.pendingNextCampaignNumber")
        let b = book()
        XCTAssertEqual(b.completed, 0)
        XCTAssertEqual(b.history?.levels, 77)
        XCTAssertEqual(b.history?.wrist, 2)
        XCTAssertEqual(b.history?.deepest, 11)
        XCTAssertEqual(b.current.id, "rov")
        XCTAssertTrue(b.notice)
        XCTAssertTrue(b.russian)
        XCTAssertFalse(b.sound)
        XCTAssertFalse(b.music)
        XCTAssertFalse(b.haptics)
        XCTAssertEqual(b.volume, 0.42)
        let storage = FlightStorage(directory: directory)
        let frozen = try Data(contentsOf: storage.archive)
        let values = try XCTUnwrap(PropertyListSerialization.propertyList(from: frozen, format: nil) as? [String: Any])
        XCTAssertEqual(values["echo.progress.stars"] as? Data, stars)
        XCTAssertEqual(values["echo.progress.wrist.v1"] as? Data, wrist)
        XCTAssertNil(values["echo.purchase.removeAds"])
        XCTAssertNil(values["echo.ads.pendingNextCampaignNumber"])
        XCTAssertEqual(old.data(forKey: "echo.progress.stars"), stars)
        b.notice = false
        b.language = "en"
        b.resetJourney()
        XCTAssertFalse(book().notice)
        XCTAssertEqual(book().language, "en")
        XCTAssertEqual(try Data(contentsOf: storage.archive), frozen)
    }

    @MainActor func testOlderPaidFreePurchaseAndGrandfatheredInstalls() throws {
        for (index, kind) in ["paid", "free", "removed", "grandfathered"].enumerated() {
            let old = UserDefaults(suiteName: suite)!
            old.set(kind, forKey: "echo.monetization.access")
            old.set(index == 0 ? "automatic" : "en", forKey: "echo.settings.language.v1")
            old.set(Data([0, 4]), forKey: "echo.progress.stars")
            old.set(Data(#"{"cleared":["wrist-10"]}"#.utf8), forKey: "echo.progress.wrist.v1")
            let dir = directory.appending(path: kind)
            let b = FlightBook(defaults: old, directory: dir)
            XCTAssertEqual(b.history?.wrist, 1)
            XCTAssertEqual(b.history?.levels, 0)
            XCTAssertEqual(b.current.number, 1)
            XCTAssertEqual(b.score, 0)
            XCTAssertNil(b.destination)
            XCTAssertEqual(old.string(forKey: "echo.monetization.access"), kind)
        }
    }

    @MainActor func testRecoveryFromCorruptSaveAndIdempotentChime() throws {
        let b = book()
        XCTAssertFalse(b.notice)
        XCTAssertTrue(b.celebrate(year: 2027))
        XCTAssertFalse(b.celebrate(year: 2027))
        b.music = false
        try Data([1, 2, 3]).write(to: FlightStorage(directory: directory).primary)
        let recovered = book()
        XCTAssertFalse(recovered.writeFailed)
        XCTAssertFalse(recovered.celebrate(year: 2027))
        XCTAssertTrue(recovered.celebrate(year: 2028))
        XCTAssertFalse(book().celebrate(year: 2027))
    }

    func testCountdownBoundariesTimeZoneAndDST() throws {
        let utc = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let ny = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let epoch = try XCTUnwrap(ISO8601DateFormatter().date(from: "2027-01-01T00:00:00Z"))
        XCTAssertEqual(NewYear.remaining(at: epoch.addingTimeInterval(-0.25), zone: utc).seconds, 1)
        XCTAssertEqual(NewYear.remaining(at: epoch, zone: utc).days, 365)
        XCTAssertEqual(NewYear.remaining(at: epoch.addingTimeInterval(365 * 86_400), zone: utc).days, 366)
        XCTAssertEqual(NewYear.remaining(at: epoch, zone: ny).hours, 5)
        let summer = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-06-02T04:00:00Z"))
        XCTAssertEqual(NewYear.remaining(at: summer, zone: ny).hours, 1)
        XCTAssertNil(NewYear.crossed(from: nil, to: epoch, zone: utc))
        XCTAssertNil(NewYear.crossed(from: epoch.addingTimeInterval(-60), to: epoch, zone: utc))
        XCTAssertNil(NewYear.crossed(from: epoch, to: epoch.addingTimeInterval(-1), zone: utc))
        XCTAssertEqual(NewYear.crossed(from: epoch.addingTimeInterval(-1), to: epoch, zone: utc), 2027)
    }

    func testScoreRoundingAndAccountIsolatedOfflineOutbox() throws {
        XCTAssertEqual(WinterBoard.points(clean: 3250), 119_674)
        XCTAssertEqual(WinterBoard.points(clean: 3249.9996), 119_674)
        XCTAssertEqual(WinterBoard.points(clean: nil), 100_000)
        var alice = WinterAccount()
        alice.record(city: "rov", distance: nil)
        XCTAssertEqual(alice.pending(.journey), 100_000)
        alice.record(city: "rov", distance: 3250)
        alice.record(city: "rov", distance: nil)
        var users = ["alice": alice, "bob": WinterAccount()]
        let persisted = try JSONEncoder().encode(users)
        users = try JSONDecoder().decode([String: WinterAccount].self, from: persisted)
        XCTAssertNil(users["bob"]?.pending(.journey))
        XCTAssertEqual(users["alice"]?.pending(.journey), 119_674)
        users["alice"]?.confirm(100_000, on: .journey)
        XCTAssertEqual(users["alice"]?.pending(.journey), 119_674)
        users["alice"]?.confirm(119_674, on: .journey)
        XCTAssertNil(users["alice"]?.pending(.journey))
        users["alice"]?.record(city: "rov", distance: 3300)
        XCTAssertNil(users["alice"]?.pending(.journey))
    }

    // Unmodified value of echo.progress.stars in the synthetic 1.0.0 showcase
    // from 9af8573:EchoTests/Monetization/BaselineProgress.json.
    private static let starsFixture = "eyJhd2FrZW5pbmctNDAiOnsiYmVzdE1vdmVzIjoxMiwiYmVzdFRpbWUiOjE4LCJzdGFycyI6M30sImF3YWtlbmluZy01NyI6eyJzdGFycyI6MywiYmVzdE1vdmVzIjoxMiwiYmVzdFRpbWUiOjE4fSwiYXdha2VuaW5nLTYxIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNjkiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy03MiI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTMxIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMiI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTE2Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNjAiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0zMCI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTE4Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMSI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTkiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0zOSI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTU0Ijp7ImJlc3RUaW1lIjoxOCwic3RhcnMiOjMsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMTQiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy02NCI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTcxIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMTciOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy02OCI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTc1Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMjQiOnsic3RhcnMiOjMsImJlc3RNb3ZlcyI6MTIsImJlc3RUaW1lIjoxOH0sImF3YWtlbmluZy00NyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTEyIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNTEiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy01MiI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTUwIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNzQiOnsic3RhcnMiOjMsImJlc3RNb3ZlcyI6MTIsImJlc3RUaW1lIjoxOH0sImF3YWtlbmluZy0xMSI6eyJiZXN0VGltZSI6MTgsInN0YXJzIjozLCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTYyIjp7InN0YXJzIjozLCJiZXN0TW92ZXMiOjEyLCJiZXN0VGltZSI6MTh9LCJhd2FrZW5pbmctMTUiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy03MCI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTIyIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNDQiOnsic3RhcnMiOjMsImJlc3RNb3ZlcyI6MTIsImJlc3RUaW1lIjoxOH0sImF3YWtlbmluZy0xOSI6eyJiZXN0VGltZSI6MTgsInN0YXJzIjozLCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTUiOnsiYmVzdFRpbWUiOjE4LCJzdGFycyI6MywiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy00MiI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTY1Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMjMiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0yNyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTUzIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMTAiOnsiYmVzdFRpbWUiOjE4LCJzdGFycyI6MywiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0zMyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTgiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0zIjp7InN0YXJzIjozLCJiZXN0TW92ZXMiOjEyLCJiZXN0VGltZSI6MTh9LCJhd2FrZW5pbmctMjgiOnsiYmVzdFRpbWUiOjE4LCJzdGFycyI6MywiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy03MyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTM0Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNDEiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy00Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMzIiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy01OSI6eyJzdGFycyI6MywiYmVzdE1vdmVzIjoxMiwiYmVzdFRpbWUiOjE4fSwiYXdha2VuaW5nLTU1Ijp7InN0YXJzIjozLCJiZXN0TW92ZXMiOjEyLCJiZXN0VGltZSI6MTh9LCJhd2FrZW5pbmctMjEiOnsiYmVzdFRpbWUiOjE4LCJzdGFycyI6MywiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy01NiI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTQ2Ijp7ImJlc3RUaW1lIjoxOCwic3RhcnMiOjMsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNyI6eyJiZXN0VGltZSI6MTgsInN0YXJzIjozLCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTYiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0zOCI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTQzIjp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMjAiOnsiYmVzdFRpbWUiOjE4LCJzdGFycyI6MywiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy03NyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTI5Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMTMiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0yNSI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTU4Ijp7ImJlc3RUaW1lIjoxOCwic3RhcnMiOjMsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctNzYiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy0zNyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTM2Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMjYiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy00OCI6eyJiZXN0TW92ZXMiOjEyLCJiZXN0VGltZSI6MTgsInN0YXJzIjozfSwiYXdha2VuaW5nLTY2Ijp7InN0YXJzIjozLCJiZXN0TW92ZXMiOjEyLCJiZXN0VGltZSI6MTh9LCJhd2FrZW5pbmctNDkiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy02MyI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfSwiYXdha2VuaW5nLTY3Ijp7InN0YXJzIjozLCJiZXN0VGltZSI6MTgsImJlc3RNb3ZlcyI6MTJ9LCJhd2FrZW5pbmctMzUiOnsic3RhcnMiOjMsImJlc3RUaW1lIjoxOCwiYmVzdE1vdmVzIjoxMn0sImF3YWtlbmluZy00NSI6eyJzdGFycyI6MywiYmVzdFRpbWUiOjE4LCJiZXN0TW92ZXMiOjEyfX0="
}
