import Foundation

/// The watch album is separate from both the phone campaign and the retired
/// ECHO room keys. Records are merged by ID only within a reset generation.
struct WristJourney: Codable, Equatable, Sendable {
    static let legacyKey = "echo.watch.progress.v1"
    static let contextKey = "santa.wrist.album.v3"
    private(set) var schema = 3
    private(set) var catalog = City.catalogRevision
    private(set) var epoch: UInt64 = 0
    private(set) var classic = [String: Double]()
    private(set) var relaxed = [String: Double]()
    private(set) var clean = [String: Double]()
    var completed: Set<String> { Set(classic.keys).union(relaxed.keys) }
    var unlocked: Int { City.all.prefix { completed.contains($0.id) }.count }
    var score: Int {
        classic.keys.reduce(0) { sum, id in
            guard let distance = clean[id] else { return sum + 100_000 }
            return sum + 110_000 + max(0, 9_999 - Int(distance / 10))
        }
    }

    func best(_ city: City, relaxed mode: Bool) -> Double? {
        (mode ? relaxed : classic)[city.id]
    }

    func isOpen(_ city: City) -> Bool { city.number <= unlocked + 1 }

    @discardableResult
    mutating func record(_ city: City, distance: Double, relaxed mode: Bool, rewinds: Int) -> Bool {
        guard Self.valid(distance), rewinds >= 0, City.all.contains(where: { $0.id == city.id }),
              isOpen(city) else { return false }
        let before = self
        let value = (distance * 1_000).rounded() / 1_000
        if mode {
            relaxed[city.id] = min(value, relaxed[city.id] ?? .infinity)
        } else {
            classic[city.id] = min(value, classic[city.id] ?? .infinity)
            if rewinds == 0 { clean[city.id] = min(value, clean[city.id] ?? .infinity) }
        }
        return self != before
    }

    mutating func reset() {
        let next = epoch + 1
        self = Self()
        epoch = next
    }

    private static func valid(_ distance: Double) -> Bool {
        distance.isFinite && distance >= 1 && distance < 1e9
    }

    private var isValid: Bool {
        schema == 3 && catalog == City.catalogRevision && epoch < UInt64.max &&
        completed.count == unlocked && classic.values.allSatisfy(Self.valid) &&
        relaxed.values.allSatisfy(Self.valid) && clean.allSatisfy { id, distance in
            Self.valid(distance) && (classic[id] ?? .infinity) <= distance
        }
    }

    @discardableResult
    mutating func merge(_ other: Self) -> Bool {
        guard other.isValid, other.epoch >= epoch else { return false }
        let before = self
        if other.epoch > epoch { self = other }
        else {
            classic.merge(other.classic, uniquingKeysWith: min)
            relaxed.merge(other.relaxed, uniquingKeysWith: min)
            clean.merge(other.clean, uniquingKeysWith: min)
        }
        return self != before
    }

    var payload: [String: Any] {
        guard let encoded = try? JSONEncoder().encode(self) else { return [:] }
        return [Self.contextKey: encoded]
    }

    static func decode(_ payload: [String: Any]) -> Self? {
        guard let data = payload[contextKey] as? Data else { return nil }
        return read(data)
    }

    private static func read(_ data: Data) -> Self? {
        guard data.count < 32_768, let result = try? JSONDecoder().decode(Self.self, from: data),
              result.isValid else { return nil }
        return result
    }

    private static var folder: URL {
        URL.applicationSupportDirectory.appending(path: "WristAlbum", directoryHint: .isDirectory)
    }

    static func load(in folder: URL = Self.folder) -> Self {
        for name in ["album.json", "previous.json"] {
            if let bytes = try? Data(contentsOf: folder.appending(path: name)), let album = read(bytes) {
                return album
            }
        }
        return Self()
    }

    func save(in folder: URL = Self.folder) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let current = folder.appending(path: "album.json")
        let previous = folder.appending(path: "previous.json")
        let bytes = try JSONEncoder().encode(self)
        guard Self.read(bytes) == self else { throw CocoaError(.fileWriteUnknown) }
        if let old = try? Data(contentsOf: current), let last = Self.read(old), last.epoch == epoch {
            try old.write(to: previous, options: .atomic)
        } else {
            // A reset must never restore the previous generation from backup.
            try bytes.write(to: previous, options: .atomic)
        }
        try bytes.write(to: current, options: .atomic)
    }
}
