import Foundation
import Observation

@MainActor @Observable
final class FlightBook {
    private let storage: FlightStorage
    private var save: FlightSave
    private var activeID: UUID?
    private var activeOwner: String?
    private var failedMigration: UserDefaults?
    var writeFailed = false

    init(defaults: UserDefaults = .standard, directory: URL? = nil) {
        let folder = directory ?? URL.applicationSupportDirectory.appendingPathComponent("Santa", isDirectory: true)
        let files = FlightStorage(directory: folder)
        storage = files
        save = FlightSave()
        do {
            if let existing = files.read(files.primary) ?? files.read(files.backup) {
                save = existing
                if files.read(files.primary) == nil { try files.write(existing) }
            } else {
                failedMigration = defaults
                let migrated = try files.migrate(defaults)
                try files.write(migrated)
                save = migrated
                failedMigration = nil
            }
            if let visit = save.night, visit.inFlight {
                // A terminated in-progress visit cannot be resumed for another
                // copy of the same rewards. Only a closed boundary survives.
                var next = save
                next.bestNight = max(next.bestNight, visit.score)
                next.night = nil
                try commit(next)
            }
        } catch {
            writeFailed = true
        }
    }

    func retryStorage() {
        do {
            if let defaults = failedMigration {
                let next = try storage.migrate(defaults)
                try storage.write(next)
                save = next
                failedMigration = nil
            } else {
                var next = save
                if let visit = next.night, visit.inFlight, activeID == nil {
                    next.bestNight = max(next.bestNight, visit.score)
                    next.night = nil
                }
                try storage.write(next)
                save = next
            }
            writeFailed = false
        } catch { writeFailed = true }
    }

    private func commit(_ next: FlightSave) throws {
        guard failedMigration == nil else { throw BookFailure.corrupt }
        guard next != save else { return }
        try storage.write(next)
        save = next
    }

    private func update(_ edit: (inout FlightSave) -> Void) {
        var next = save
        edit(&next)
        do { try commit(next) } catch { writeFailed = true }
    }

    var settings: SettingsState { save.preferences }
    var relaxed: Bool {
        get { settings.relaxed }
        set { update { $0.preferences.relaxed = newValue } }
    }
    var language: String {
        get { settings.language }
        set { update { $0.preferences.language = newValue } }
    }
    var russian: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-russian") { return true }
        #endif
        return language == "ru" || (language == "automatic" && Bundle.main.preferredLocalizations.first == "ru")
    }
    func text(_ english: String, _ russianText: String) -> String { russian ? russianText : english }
    func name(_ city: City) -> String { russian ? city.russianName : city.name }

    var sound: Bool {
        get { settings.sound }
        set { update { $0.preferences.sound = newValue } }
    }
    var music: Bool {
        get { settings.music }
        set { update { $0.preferences.music = newValue } }
    }
    var volume: Double {
        get { settings.volume }
        set { update { $0.preferences.volume = max(0, min(1, newValue)) } }
    }
    var haptics: Bool {
        get { settings.haptics }
        set { update { $0.preferences.haptics = newValue } }
    }
    var ticking: Bool {
        get { settings.ticking }
        set { update { $0.preferences.ticking = newValue } }
    }
    var decoration: Int {
        get { settings.decoration }
        set { update { $0.preferences.decoration = max(0, min(newValue, completed / 5)) } }
    }
    var notice: Bool {
        get { save.notice }
        set { update { $0.notice = newValue } }
    }
    var history: EchoHistory? { save.history }
    var completed: Int { save.completed }
    var current: City { City.all[min(completed, City.all.count - 1)] }
    var complete: Bool { completed == City.all.count }
    var score: Int { save.score }
    var endlessBest: Int { save.bestNight }
    var medals: Set<FlightMedal> { save.medals }
    // Honor runs started before the unlock was added. A reset clears
    // postcards but leaves previously earned medals and access intact.
    var nightUnlocked: Bool {
        complete || save.nightPass == true || save.bestNight > 0 || save.night != nil || medals.contains(.atlas)
    }
    var watchBest: Int { save.watchBest }
    var checkpoint: NightVisit? { save.night?.inFlight == false ? save.night : nil }
    func record(_ city: City) -> CityRecord? { save.records[city.id] }
    func isOpen(_ city: City) -> Bool { city.number <= completed + 1 }

    func celebrate(year: Int) -> Bool {
        guard year > settings.chimeYear else { return false }
        update { $0.preferences.chimeYear = year }
        return settings.chimeYear == year
    }

    var destination: WinterDestination? {
        if let pending = save.destination { return pending }
        return save.activeCity.map(WinterDestination.flight)
    }

    func presented(_ city: City, album: Bool) {
        let expected: WinterDestination = album ? .album(city.id) : .flight(city.id)
        guard save.destination == expected else { return }
        update { $0.destination = nil }
    }

    func startEndless() throws -> FlightRequest {
        guard nightUnlocked else { throw BookFailure.unearned }
        let visit = NightVisit(owner: WinterCenter.shared.account)
        var next = save
        next.night = visit
        next.nightPass = true
        next.activeCity = nil
        next.destination = nil
        try commit(next)
        return FlightRequest(night: visit)
    }

    func begin(_ request: FlightRequest) throws {
        if activeID == request.id { return }
        var next = save
        if request.endless {
            guard var visit = checkpoint, request == FlightRequest(night: visit) else { throw BookFailure.invalidVisit }
            next.nightPass = true
            visit.inFlight = true
            next.night = visit
            next.activeCity = nil
        } else {
            guard City.all.contains(request.city), isOpen(request.city),
                  (request.city.number <= completed) == request.replay else { throw BookFailure.unearned }
            next.night = nil
            next.activeCity = request.city.id
        }
        try commit(next)
        activeID = request.id
        activeOwner = WinterCenter.shared.account
    }

    func abandon(_ request: FlightRequest) throws {
        guard activeID == request.id else { return }
        var next = save
        if request.endless, next.night?.attempt == request.id { next.night = nil }
        next.activeCity = nil
        next.destination = nil
        try commit(next)
        activeID = nil
    }

    /// Only a first unlock writes during a flight. The terminal delivery and
    /// city results are committed atomically by finish, including on retry.
    func recordDelivery(_ request: FlightRequest, world: FlightWorld) {
        guard activeID == request.id, request.city == world.city, request.endless == world.endless,
              world.phase == .playing, !world.delivered.isEmpty else { return }
        update { $0.awardDeliveries(in: world, previousGifts: request.gifts) }
    }

    /// No animation callback writes a second result. The pending destination
    /// survives a process exit, even before the first frame of the watch.
    @discardableResult
    func finish(_ request: FlightRequest, world: FlightWorld) throws -> FlightRequest? {
        if save.lastAttempt == request.id {
            if let checkpoint, request.endless { return FlightRequest(night: checkpoint) }
            if case .flight(let id) = save.destination, let city = City.all.first(where: { $0.id == id }) {
                return FlightRequest(city: city, relaxed: relaxed)
            }
            return nil
        }
        guard activeID == request.id, request.city == world.city, request.relaxed == world.relaxed, request.endless == world.endless,
              world.phase == .won || (request.endless && world.phase == .crashed) else { throw BookFailure.invalidVisit }
        var next = save
        next.awardDeliveries(in: world, previousGifts: request.gifts)
        next.lastAttempt = request.id
        next.activeCity = nil
        next.destination = nil
        let owner = activeOwner == WinterCenter.shared.account ? activeOwner : nil
        var destination: FlightRequest?
        if request.endless {
            guard var visit = save.night, visit.inFlight, request == FlightRequest(night: visit)
            else { throw BookFailure.invalidVisit }
            visit.score += world.delivered.count
            next.bestNight = max(visit.score, next.bestNight)
            if let owner, visit.owner == owner {
                next.accounts[owner, default: WinterAccount()].offer(visit.score, on: .endless)
            }
            if world.phase == .won {
                visit.index += 1
                visit.attempt = UUID()
                visit.inFlight = false
                next.night = visit
                destination = FlightRequest(night: visit)
            } else { next.night = nil }
        } else {
            let city = request.city
            guard isOpen(city), world.distance > 0, world.distance.isFinite else { throw BookFailure.unearned }
            next.records[city.id, default: CityRecord()].save(
                distance: world.distance, calm: world.relaxed, rewound: world.rewinds > 0, path: world.path
            )
            if !world.relaxed, let owner {
                next.accounts[owner, default: WinterAccount()].record(
                    city: city.id, distance: world.rewinds == 0 ? world.distance : nil
                )
            }
            if request.replay || city.number == City.all.count {
                next.destination = .album(city.id)
            } else {
                let following = City.all[city.number]
                destination = FlightRequest(city: following, relaxed: relaxed)
                next.destination = .flight(following.id)
            }
        }
        try commit(next)
        activeID = nil
        WinterCenter.shared.sync(self)
        return destination
    }

    func recordWatch(_ score: Int, relaxed: Bool) {
        guard !relaxed, (0...3_600_000).contains(score) else { return }
        // The wrist album belongs to the device. Never infer an account from
        // the currently signed-in phone when a delayed Watch packet arrives.
        update { $0.watchBest = score }
    }

    func pending(_ board: WinterBoard, account: String) -> Int? { save.accounts[account]?.pending(board) }
    func confirm(_ score: Int, board: WinterBoard, account: String) {
        update { $0.accounts[account]?.confirm(score, on: board) }
    }

    func resetJourney() {
        update {
            $0.destination = nil
            $0.activeCity = nil
            $0.lastAttempt = nil
            $0.remember($0.medals)
            $0.records = [:]
            $0.preferences.decoration = 0
            $0.accounts = [:]
        }
        activeID = nil
    }
}
