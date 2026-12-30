import Foundation

enum NewYear {
    static func target(at date: Date, zone: TimeZone = .autoupdatingCurrent) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.dateInterval(of: .year, for: date)?.end ?? date
    }

    static func remaining(at date: Date, zone: TimeZone = .autoupdatingCurrent)
        -> (days: Int, hours: Int, minutes: Int, seconds: Int) {
        let total = Int(ceil(max(0, target(at: date, zone: zone).timeIntervalSince(date))))
        return (total / 86_400, total / 3_600 % 24, total / 60 % 60, total % 60)
    }

    /// Observe adjacent, visible clock readings only. A cold start, an absence,
    /// a new time zone, or a manual clock correction cannot replay old chimes.
    static func crossed(from before: Date?, to now: Date, zone: TimeZone = .autoupdatingCurrent) -> Int? {
        guard let before, now.timeIntervalSince(before) > 0, now.timeIntervalSince(before) <= 3,
              target(at: before, zone: zone).timeIntervalSince(now) <= 0 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.component(.year, from: now)
    }
}

enum WinterBoard: String, Codable, CaseIterable, Sendable {
    case journey = "santa.journey.v1"
    case endless = "santa.endless.v1"
    case wrist = "santa.wrist.v1"

    static func points(clean distance: Double?) -> Int {
        guard let distance, distance.isFinite, distance >= 0 else { return 100_000 }
        let rounded = (distance * 1000).rounded() / 1000
        return 110_000 + max(0, 9999 - Int(min(9999, floor(rounded / 10))))
    }
}

struct WinterAccount: Codable, Equatable {
    var journey: [String: Int] = [:]
    var desired: [String: Int] = [:]
    var accepted: [String: Int] = [:]

    mutating func offer(_ score: Int, on board: WinterBoard) {
        desired[board.rawValue] = max(score, desired[board.rawValue] ?? 0)
    }

    mutating func record(city: String, distance: Double?) {
        journey[city] = max(journey[city] ?? 0, WinterBoard.points(clean: distance))
        offer(journey.values.reduce(0, +), on: .journey)
    }

    func pending(_ board: WinterBoard) -> Int? {
        let score = desired[board.rawValue] ?? 0
        return score > (accepted[board.rawValue] ?? 0) ? score : nil
    }

    mutating func confirm(_ score: Int, on board: WinterBoard) {
        guard score <= desired[board.rawValue, default: 0] else { return }
        accepted[board.rawValue] = max(accepted[board.rawValue] ?? 0, score)
    }
}

struct FlightRequest: Identifiable, Equatable {
    let id: UUID
    let city: City
    let relaxed: Bool
    let replay: Bool
    let series: UUID?
    let visit: Int
    let gifts: Int
    var endless: Bool { series != nil }

    init(city: City, relaxed: Bool = false, replay: Bool = false) {
        id = UUID()
        self.city = city
        self.relaxed = relaxed
        self.replay = replay
        series = nil
        visit = 0
        gifts = 0
    }

    init(night: NightVisit) {
        id = night.attempt
        city = City.endless(seed: 0, depth: night.index)
        relaxed = false
        replay = false
        series = night.series
        visit = night.index
        gifts = night.score
    }

    func retry(relaxed: Bool) -> Self {
        Self(city: city, relaxed: relaxed, replay: replay)
    }
}

struct NightVisit: Codable, Equatable {
    var series = UUID()
    var attempt = UUID()
    var index = 0
    var score = 0
    var inFlight = false
    var owner: String?
}

struct CityRecord: Codable, Equatable {
    var normal: Double?
    var relaxed: Double?
    var clean: Double?
    /// A small postcard polyline, independent of the replay and touch history.
    var line: [[Int]] = []

    mutating func save(distance: Double, calm: Bool, rewound: Bool, path: [Vec2]) {
        let length = (distance * 1000).rounded() / 1000
        if calm {
            relaxed = min(relaxed ?? .infinity, length)
            return
        }
        normal = min(normal ?? .infinity, length)
        guard !rewound, length < (clean ?? .infinity) else { return }
        clean = length
        let spacing = max(1, (path.count + 95) / 96)
        line = stride(from: 0, to: path.count, by: spacing).map { i in
            [Int(path[i].x.rounded()), Int(path[i].y.rounded())]
        }
        if let end = path.last { line.append([Int(end.x.rounded()), Int(end.y.rounded())]) }
    }
}

struct SettingsState: Equatable, Codable {
    var language = "automatic"
    var sound = true
    var music = true
    var haptics = true
    var ticking = false
    var volume = 0.82
    var relaxed = false
    var decoration = 0
    var chimeYear = 0
}

struct EchoHistory: Equatable, Codable {
    var levels = 0
    var stars = 0
    var wrist = 0
    var deepest = 0
    var bestTime: Double?

    init(_ source: [String: Any]) {
        func object(_ suffix: String) -> [String: Any] {
            guard let data = source["echo.progress." + suffix] as? Data else { return [:] }
            return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
        }
        var cleared = [String: Int]()
        for (key, value) in object("stars") {
            guard let row = value as? [String: Any],
                  let count = row["stars"] as? Int, (1...3).contains(count),
                  !key.hasPrefix("daily"), !key.hasPrefix("endless-") else { continue }
            let id = key.components(separatedBy: "::").first ?? key
            cleared[id] = max(cleared[id] ?? 0, count)
            if let time = row["bestTime"] as? Double, time.isFinite, time > 0 {
                bestTime = min(bestTime ?? .infinity, time)
            }
        }
        levels = cleared.count
        stars = cleared.values.reduce(0, +)
        wrist = Set((object("wrist.v1")["cleared"] as? [String]) ?? []).count
        deepest = max(0, object("endless.v1")["bestDepth"] as? Int ?? 0)
    }
}

enum WinterDestination: Codable, Equatable {
    case flight(String)
    case album(String)
}

struct FlightSave: Codable, Equatable {
    var schema = 2
    var catalog = City.catalogRevision
    var preferences = SettingsState()
    var records: [String: CityRecord] = [:]
    var night: NightVisit?
    var bestNight = 0
    var medalIDs: Set<String>?
    var nightPass: Bool?
    var watchBest = 0
    var lastAttempt: UUID?
    var destination: WinterDestination?
    var activeCity: String?
    var accounts: [String: WinterAccount] = [:]
    var history: EchoHistory?
    var notice = false

    var completed: Int { City.all.prefix { records[$0.id] != nil }.count }
    var score: Int { records.values.reduce(0) { $0 + ($1.normal == nil ? 0 : WinterBoard.points(clean: $1.clean)) } }

    var valid: Bool {
        guard schema == 2, catalog == City.catalogRevision, completed == records.count,
              (0...1).contains(preferences.volume), (0...6).contains(preferences.decoration),
              bestNight >= 0, watchBest >= 0 else { return false }
        if let night, !(0..<Int.max / 32).contains(night.index) || !(0..<Int.max / 2).contains(night.score) { return false }
        for record in records.values {
            guard record.normal != nil || record.relaxed != nil,
                  [record.normal, record.relaxed, record.clean].compactMap({ $0 }).allSatisfy({ $0.isFinite && $0 > 0 }),
                  record.line.count <= 97,
                  record.line.allSatisfy({ $0.count == 2 && (0...1000).contains($0[0]) && (0...1500).contains($0[1]) })
            else { return false }
        }
        return true
    }
}

enum BookFailure: Error { case corrupt, invalidVisit, unearned }

/// Use one atomic file for all state, including the pending destination and
/// delivery queue. Never copy a corrupt primary over a known good backup.
struct FlightStorage {
    let directory: URL
    var primary: URL { directory.appendingPathComponent("journey-v2.json") }
    var backup: URL { directory.appendingPathComponent("journey-v2.last-good") }
    var archive: URL { directory.appendingPathComponent("echo-v1.plist") }

    func read(_ url: URL) -> FlightSave? {
        guard let data = try? Data(contentsOf: url),
              let book = try? JSONDecoder().decode(FlightSave.self, from: data), book.valid else { return nil }
        return book
    }

    func write(_ value: FlightSave) throws {
        guard value.valid else { throw BookFailure.corrupt }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(value)
        if read(primary) != nil {
            try Data(contentsOf: primary).write(to: backup, options: .atomic)
        } else {
            if let damaged = try? Data(contentsOf: primary) {
                let saved = directory.appendingPathComponent("unreadable-\(UUID().uuidString).json")
                try damaged.write(to: saved, options: .atomic)
            }
            if read(backup) == nil { try data.write(to: backup, options: .atomic) }
        }
        try data.write(to: primary, options: .atomic)
        guard read(primary) == value else { throw BookFailure.corrupt }
    }

    func migrate(_ defaults: UserDefaults) throws -> FlightSave {
        let settings: Set<String> = ["echo.settings.language.v1", "echo.settings.sound",
                                     "echo.settings.soundVolume", "echo.settings.haptics"]
        var old = defaults.dictionaryRepresentation().filter {
            $0.key.hasPrefix("echo.progress.") || settings.contains($0.key)
        }
        if FileManager.default.fileExists(atPath: archive.path) {
            let frozen = try PropertyListSerialization.propertyList(from: Data(contentsOf: archive), format: nil)
            guard let values = frozen as? [String: Any] else { throw BookFailure.corrupt }
            old = values
        } else if !old.isEmpty {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try PropertyListSerialization.data(fromPropertyList: old, format: .binary, options: 0)
            try data.write(to: archive, options: .atomic)
            guard try Data(contentsOf: archive) == data else { throw BookFailure.corrupt }
        }
        var book = FlightSave()
        if old.keys.contains(where: { $0.hasPrefix("echo.progress.") }) {
            book.history = EchoHistory(old)
            book.notice = true
        }
        if let language = old["echo.settings.language.v1"] as? String, ["en", "ru"].contains(language) {
            book.preferences.language = language
        }
        if let volume = old["echo.settings.soundVolume"] as? NSNumber, volume.doubleValue.isFinite {
            book.preferences.volume = min(1, max(0, volume.doubleValue))
        }
        if let value = old["echo.settings.sound"] as? Bool {
            book.preferences.sound = value
            book.preferences.music = value
        }
        book.preferences.haptics = old["echo.settings.haptics"] as? Bool ?? true
        return book
    }
}
