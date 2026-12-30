import StoreKit
import SwiftUI

@main
struct WinterApp: App {
    var body: some Scene { WindowGroup { WinterRoot() } }
}

private enum WinterPage: Equatable {
    case home
    case album(Int)
    case night(finale: Bool)
    case flight(FlightRequest)
    var home: Bool { if case .home = self { true } else { false } }
}

private enum HomeSheet: String, Identifiable {
    case settings, records
    var id: String { rawValue }
}

private struct WinterRoot: View {
    @State private var book = WinterRoot.openBook()
    @Environment(\.scenePhase) private var phase
    @State private var page = WinterPage.home
    @State private var sheet: HomeSheet?
    @State private var leavingNight: City?
    @State private var booted = false
    @State private var capture = false
    @State private var retry: FlightRequest?
    @AppStorage("santa.minute.prologue.seen") private var seenMinute = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var reading = false
    @State private var screening: MinuteScreening?
    @Environment(\.requestReview) private var requestReview
    @AppStorage("santa.review.requestedVersion") private var reviewedVersion = ""
    @State private var earnedPostcard = false

    // The next flight starts automatically. Wait until the player chooses
    // to rest at home, and cancel the delay if they start anything else.
    private var reviewOpportunity: Bool {
        earnedPostcard && book.completed >= 3 && page.home && phase == .active &&
        !capture && sheet == nil && !reading && screening == nil && !book.writeFailed &&
        leavingNight == nil && retry == nil
    }

    private var pages: some View {
        ZStack {
            Color.winterInk.ignoresSafeArea()
            switch page {
            case .home:
                WinterHome(book: book, visible: sheet == nil && phase == .active && !reading && screening == nil,
                           play: { book.complete ? enterNight() : open(book.current) },
                           atlas: { album(book.current.number) }, story: { reading = true }, night: enterNight,
                           records: { sheet = .records }, settings: { sheet = .settings })
            case .album(let number):
                WinterAtlas(book: book, start: number, back: { page = .home }, play: open, story: { reading = true })
                    .onAppear { book.presented(City.all[number - 1], album: true) }
            case .night(let finale):
                NightBriefing(book: book, finale: finale, back: { page = .home },
                              journey: { open(book.current) }, album: { album(book.current.number) },
                              start: startNight, resume: { launch(FlightRequest(night: $0)) })
                    .onAppear {
                        if finale { book.presented(book.current, album: true) }
                    }
            case .flight(let request):
                FlightScreen(request: request, book: book, onLeave: { number in
                    guard page == .flight(request) else { return }
                    if !capture {
                        do { try book.abandon(request) }
                        catch { book.writeFailed = true; return }
                    }
                    if let number {
                        if !request.endless, !request.replay, number == City.all.count, book.complete {
                            page = .night(finale: true)
                        } else { album(number) }
                    } else { page = .home }
                }, onNext: { next in
                    guard page == .flight(request) else { return }
                    launch(next)
                })
                .id(request.id)
                .onAppear { if !capture { book.presented(request.city, album: false) } }
            }
        }
        .coordinateSpace(name: "flightAwards")
        .overlayPreferenceValue(MedalClearance.self) { top in
            FlightMedalRibbon(book: book, clearance: top)
        }
        .disabled(reading || screening != nil)
        .accessibilityHidden(reading || screening != nil)
        .overlay {
            if reading {
                MinuteBook(book: book, close: { reading = false }, playMovie: { screening = .replay })
                    .background(Color.polarNight.ignoresSafeArea())
                    .disabled(screening != nil)
                    .accessibilityHidden(screening != nil)
            }
        }
        .overlay {
            if let showing = screening {
                MinuteCinema(book: book) { finish(showing) }
            }
        }
    }

    var body: some View {
        pages
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .environment(\.locale, Locale(identifier: book.russian ? "ru_RU" : "en_US"))
        .onAppear(perform: bootstrap)
        .onChange(of: book.completed) { before, after in
            earnedPostcard = after > before
        }
        .task(id: reviewOpportunity) {
            guard reviewOpportunity,
                  let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
                  version != reviewedVersion else { return }
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            guard !Task.isCancelled, reviewOpportunity, version != reviewedVersion else { return }
            reviewedVersion = version
            requestReview()
        }
        .onChange(of: phase, initial: true) {
            audio()
            if phase == .active { WinterCenter.shared.sync(book) }
        }
        .onChange(of: book.settings) { audio() }
        .onChange(of: page.home) { audio() }
        .onChange(of: sheet) { audio() }
        .onChange(of: screening) { audio() }
        .onChange(of: reading) { audio() }
        .fullScreenCover(item: $sheet) { item in
            switch item {
            case .settings: SettingsView(book: book, allowReset: true)
            case .records:
                WinterRecords(book: book) {
                    sheet = nil
                    album(book.current.number)
                }
            }
        }
        .confirmationDialog(book.text("End the saved night and switch to Journey?",
                                      "Завершить сохранённую серию и перейти к Путешествию?"),
                            isPresented: Binding(get: { leavingNight != nil }, set: { if !$0 { leavingNight = nil } }),
                            titleVisibility: .visible, presenting: leavingNight) { city in
            Button(book.text("End run", "Завершить серию"), role: .destructive) { startCity(city) }
            Button(book.text("Cancel", "Отмена"), role: .cancel) {}
        }
        .alert(book.text("Couldn’t save your progress", "Не удалось сохранить прогресс"),
               isPresented: $book.writeFailed) {
            Button(book.text("Try again", "Повторить")) {
                book.retryStorage()
                if !book.writeFailed, let retry { launch(retry) }
            }
        } message: {
            Text(book.text("Check the available storage on your device.", "Проверьте свободное место на устройстве."))
        }
    }

    private static func openBook() -> FlightBook {
        #if DEBUG
        if ShellPreview.requested { return ShellPreview.book() }
        #endif
        return FlightBook()
    }

    private func bootstrap() {
        guard !booted else { return }
        booted = true
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-nightFlight"), let visit = book.checkpoint {
            launch(FlightRequest(night: visit))
            return
        }
        if args.contains("-nightGate") || args.contains("-nightCheckpoint") {
            page = .night(finale: args.contains("-nightGate") && book.complete)
            return
        }
        if args.contains("-minuteIntro") {
            capture = true
            screening = .prologue(City.all[0])
            return
        }
        if args.contains("-minuteBook") {
            capture = true
            reading = true
            if args.contains("-minuteReplay") { screening = .replay }
            return
        }
        if let i = args.firstIndex(of: "-santa"), args.indices.contains(i + 1),
           let city = City.all.first(where: { $0.id == args[i + 1] }) {
            capture = true
            page = .flight(FlightRequest(city: city))
            return
        }
        if let i = args.firstIndex(of: "-atlas"), args.indices.contains(i + 1), let index = Int(args[i + 1]) {
            album(index)
            return
        }
        if args.contains("-settings") || args.contains("-history") || args.contains("-policy") || args.contains("-terms") {
            sheet = .settings
            return
        }
        if args.contains("-records") { sheet = .records; return }
        if args.contains("-postcard") || args.contains("-keepsakes") || args.contains("-sampleAlbum") {
            album(ShellPreview.number(after: "-postcard") ?? min(3, max(1, book.completed)))
            return
        }
        if ShellPreview.requested { return }
        #endif
        WinterCenter.shared.restore(book)
        FlightPhoneLink.shared.onScore = { [weak book] score, relaxed in book?.recordWatch(score, relaxed: relaxed) }
        FlightPhoneLink.shared.activate()
        switch book.destination {
        case .flight(let id):
            if let city = City.all.first(where: { $0.id == id }), book.isOpen(city) {
                if book.checkpoint != nil { leavingNight = city } else { startCity(city, restoring: true) }
            }
        case .album(let id):
            if let city = City.all.first(where: { $0.id == id }) { album(city.number) }
        case nil: break
        }
    }

    private func audio() {
        WinterSound.shared.configure(book: book, home: page.home && sheet == nil && !reading, active: phase == .active && screening == nil)
    }

    private func album(_ number: Int) { page = .album(min(City.all.count, max(1, number))) }
    private func open(_ city: City) {
        guard book.isOpen(city) else { return }
        if book.checkpoint != nil { leavingNight = city } else { startCity(city) }
    }

    private func startCity(_ city: City, restoring: Bool = false) {
        if MinuteScreening.automatic(seen: seenMinute, restoring: restoring, reduced: reduced, voiceOver: voiceOver) {
            screening = .prologue(city)
            return
        }
        beginCity(city)
    }

    private func finish(_ showing: MinuteScreening) {
        guard screening == showing else { return }
        screening = nil
        if !capture { seenMinute = true }
        if case .prologue(let city) = showing { beginCity(city) }
    }

    private func beginCity(_ city: City) {
        launch(FlightRequest(city: city, relaxed: book.relaxed, replay: city.number <= book.completed))
    }

    private func launch(_ request: FlightRequest) {
        do {
            if !capture { try book.begin(request) }
            retry = nil
            page = .flight(request)
        } catch { retry = request; book.writeFailed = true }
    }

    private func enterNight() {
        page = .night(finale: false)
    }

    private func startNight() {
        guard book.nightUnlocked else { return }
        do { launch(try book.startEndless()) } catch { book.writeFailed = true }
    }
}

extension Color {
    static let winterInk = Color(red: 0.065, green: 0.145, blue: 0.235)
    static let winterGold = Color(red: 1, green: 0.815, blue: 0.474)
    static let winterCream = Color(red: 1, green: 0.948, blue: 0.827)
    static let winterRed = Color(red: 0.69, green: 0.10, blue: 0.175)
}

typealias WinterButton = StoryButtonStyle

#if DEBUG
/// Capture sessions use a fresh directory and an isolated defaults suite.
/// No data from the owner's Application Support folder is opened or mutated.
@MainActor
enum ShellPreview {
    static var requested: Bool {
        let flags: Set<String> = ["-settings", "-records", "-history", "-sampleAlbum", "-atlas", "-postcard",
                                  "-keepsakes", "-minuteBook", "-minuteIntro", "-policy", "-terms", "-santa", "-home",
                                  "-nightFlight", "-nightGate", "-nightCheckpoint"]
        return !flags.isDisjoint(with: CommandLine.arguments)
    }

    static func number(after key: String) -> Int? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: key), args.indices.contains(index + 1),
              let value = Int(args[index + 1]) else { return nil }
        return max(1, min(value, City.all.count))
    }

    static func book() -> FlightBook {
        let args = CommandLine.arguments
        let name = "StoryPreview-" + UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        let storage = FlightStorage(directory: directory)
        var state = FlightSave()
        if args.contains("-history") || args.contains("-settings") {
            var history = EchoHistory([:])
            history.levels = 21
            history.stars = 52
            history.wrist = 4
            history.deepest = 7
            history.bestTime = 12.48
            state.history = history
        }
        if args.contains("-nightFlight") || args.contains("-nightCheckpoint") {
            let depth = args.firstIndex(of: "-nightFlight").flatMap { index in
                args.indices.contains(index + 1) ? Int(args[index + 1]) : nil
            } ?? 4
            let index = min(1_000, max(0, depth))
            let score = (0..<index).reduce(0) { $0 + City.endless(depth: $1).houses.count }
            state.night = NightVisit(index: index, score: score)
            state.bestNight = score
            for city in City.all {
                state.records[city.id] = CityRecord(normal: 2_500)
            }
        }
        let count = number(after: "-sampleAlbum") ?? (args.contains("-keepsakes") ? 15 : 4)
        if args.contains("-sampleAlbum") || args.contains("-postcard") || args.contains("-keepsakes") {
            let needed = max(count, number(after: "-postcard") ?? 0)
            for city in City.all.prefix(needed) {
                let world = FlightWorld(city: city)
                for house in city.houses {
                    while world.phase == .playing && world.player.distance(to: house.position) > 18 && world.tickIndex < 3600 {
                        world.step(dt: 1 / 60, target: house.position)
                    }
                }
                while world.phase == .playing, world.tickIndex < 3600, let goal = city.houses.last?.position {
                    world.step(dt: 1 / 60, target: goal)
                }
                guard world.phase == .won else { break }
                state.records[city.id, default: CityRecord()].save(distance: world.distance, calm: false,
                                                                  rewound: false, path: world.path)
            }
        }
        try? storage.write(state)
        return FlightBook(defaults: UserDefaults(suiteName: name)!, directory: directory)
    }
}
#endif
