import SwiftUI
import ImageIO
import WatchKit

enum Winter {
    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: "watch.\(key)", value: nil, table: "Winter")
    }

    static func city(_ city: City) -> String {
        Bundle.main.preferredLocalizations.first?.hasPrefix("ru") == true ? city.russianName : city.name
    }

    static func landmark(_ city: City) -> String {
        let key = String(format: "city%02da", city.number)
        return Bundle.main.url(forResource: key, withExtension: "png") != nil ? key : "cottage1"
    }

    /// SwiftUI's watchOS asset lookup skips loose PNG files. Load only a
    /// thumbnail for the menu and cache it across countdown updates.
    @MainActor private static let thumbnails = NSCache<NSString, CGImage>()
    @MainActor static func image(_ key: String) -> Image {
        if let cached = thumbnails.object(forKey: key as NSString) {
            return Image(decorative: cached, scale: 2)
        }
        let pixels = key == "village" ? 520 : key == "TillyWrist" ? 420 : 142
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels
        ]
        guard let file = Bundle.main.url(forResource: key, withExtension: key == "TillyWrist" ? "jpg" : "png"),
              let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return Image(systemName: "gift.fill")
        }
        thumbnails.setObject(image, forKey: key as NSString)
        return Image(decorative: image, scale: 2)
    }

    static let gold = Color(red: 1, green: 0.83, blue: 0.51)
    static let cream = Color(red: 1, green: 0.96, blue: 0.86)
    static let berry = Color(red: 0.72, green: 0.12, blue: 0.17)
    static let sky = Color(red: 0.07, green: 0.13, blue: 0.22)
    static let pine = Color(red: 0.13, green: 0.33, blue: 0.36)
}

@MainActor
@Observable
final class WatchStore {
    static let shared = WatchStore()
    private let defaults: UserDefaults
    private(set) var progress: WristJourney
    var relaxed: Bool { didSet { defaults.set(relaxed, forKey: "santa.watch.relaxed") } }
    var haptics: Bool { didSet { defaults.set(haptics, forKey: "santa.watch.haptics") } }
    var showMigration: Bool {
        didSet { if !showMigration { defaults.set(true, forKey: "santa.watch.legacyNoted") } }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        progress = WristJourney.load()
        relaxed = defaults.bool(forKey: "santa.watch.relaxed")
        haptics = defaults.object(forKey: "santa.watch.haptics") as? Bool ?? true
        showMigration = defaults.data(forKey: WristJourney.legacyKey) != nil
            && !defaults.bool(forKey: "santa.watch.legacyNoted")
    }

    var clears: Int { progress.unlocked }
    var current: City { City.all[min(clears, City.all.count - 1)] }

    func record(_ world: FlightWorld) throws {
        guard world.phase == .won, progress.isOpen(world.city) else { throw CocoaError(.fileWriteUnknown) }
        var next = progress
        guard next.record(world.city, distance: world.distance, relaxed: world.relaxed,
                          rewinds: world.rewinds) else { return }
        try persist(next)
    }

    func receive(_ incoming: WristJourney?) {
        var next = progress
        if let incoming, next.merge(incoming) {
            try? persist(next)
        } else if incoming != progress {
            WatchLink.shared.sync(progress)
        }
    }

    func reset() throws {
        var next = progress
        next.reset()
        try persist(next)
    }

    private func persist(_ next: WristJourney) throws {
        try next.save()
        progress = next
        WatchLink.shared.sync(next)
    }

    func haptic(_ type: WKHapticType) {
        if haptics { WKInterfaceDevice.current().play(type) }
    }
}
