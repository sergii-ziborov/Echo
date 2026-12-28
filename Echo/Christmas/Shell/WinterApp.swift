import SwiftUI

@main
struct WinterApp: App {
    var body: some Scene { WindowGroup { WinterRoot() } }
}

private enum WinterPage: Equatable {
    case home
    case album(Int)
    case flight(FlightRequest)
    var home: Bool { if case .home = self { true } else { false } }
}

private enum HomeSheet: String, Identifiable {
    case settings, records
    var id: String { rawValue }
}

private struct WinterRoot: View {
    @State private var book = FlightBook()
    @Environment(\.scenePhase) private var phase
    @State private var page = WinterPage.home
    @State private var sheet: HomeSheet?
    @State private var promptNight = false
    @State private var leavingNight: City?
    @State private var booted = false
    @State private var capture = false
    @State private var retry: FlightRequest?

    var body: some View {
        ZStack {
            Color.winterInk.ignoresSafeArea()
            switch page {
            case .home:
                WinterHome(book: book, visible: sheet == nil && phase == .active && !promptNight,
                           play: { book.complete ? album(book.current.number) : open(book.current) },
                           atlas: { album(book.current.number) }, night: enterNight,
                           records: { sheet = .records }, settings: { sheet = .settings })
            case .album(let number):
                WinterAtlas(book: book, start: number, back: { page = .home }, play: open)
                    .onAppear { book.presented(City.all[number - 1], album: true) }
            case .flight(let request):
                FlightScreen(request: request, book: book, onLeave: { number in
                    guard page == .flight(request) else { return }
                    if !capture {
                        do { try book.abandon(request) }
                        catch { book.writeFailed = true; return }
                    }
                    if let number { album(number) } else { page = .home }
                }, onNext: { next in
                    guard page == .flight(request) else { return }
                    launch(next)
                })
                .id(request.id)
                .onAppear { if !capture { book.presented(request.city, album: false) } }
            }
        }
        .preferredColorScheme(.dark)
        .environment(\.locale, Locale(identifier: book.russian ? "ru" : "en"))
        .onAppear(perform: bootstrap)
        .onChange(of: phase, initial: true) {
            audio()
            if phase == .active { WinterCenter.shared.sync(book) }
        }
        .onChange(of: book.settings) { audio() }
        .onChange(of: page.home) { audio() }
        .onChange(of: sheet) { audio() }
        .sheet(item: $sheet) { item in
            switch item {
            case .settings: SettingsView(book: book, allowReset: true)
            case .records:
                WinterRecords(book: book) {
                    sheet = nil
                    album(book.current.number)
                }
            }
        }
        .confirmationDialog(book.text("Endless Night", "Бесконечная ночь"),
                            isPresented: $promptNight, titleVisibility: .visible) {
            if let visit = book.checkpoint {
                Button(book.text("Continue", "Продолжить") + " · \(visit.score)") { launch(FlightRequest(night: visit)) }
                Button(book.text("End this run and start over", "Завершить серию и начать заново"), role: .destructive) {
                    startNight()
                }
            }
            Button(book.text("Cancel", "Отмена"), role: .cancel) {}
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

    private func bootstrap() {
        guard !booted else { return }
        booted = true
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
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
        #endif
        FlightPhoneLink.shared.onScore = { [weak book] score, relaxed in book?.recordWatch(score, relaxed: relaxed) }
        FlightPhoneLink.shared.activate()
        switch book.destination {
        case .flight(let id):
            if let city = City.all.first(where: { $0.id == id }), book.isOpen(city) { open(city) }
        case .album(let id):
            if let city = City.all.first(where: { $0.id == id }) { album(city.number) }
        case nil: break
        }
    }

    private func audio() {
        WinterSound.shared.configure(book: book, home: page.home && sheet == nil, active: phase == .active)
    }

    private func album(_ number: Int) { page = .album(min(City.all.count, max(1, number))) }
    private func open(_ city: City) {
        guard book.isOpen(city) else { return }
        if book.checkpoint != nil { leavingNight = city } else { startCity(city) }
    }

    private func startCity(_ city: City) {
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
        if book.checkpoint != nil { promptNight = true } else { startNight() }
    }

    private func startNight() {
        do { launch(try book.startEndless()) } catch { book.writeFailed = true }
    }
}

extension Color {
    static let winterInk = Color(red: 0.065, green: 0.145, blue: 0.235)
    static let winterGold = Color(red: 1, green: 0.815, blue: 0.474)
    static let winterCream = Color(red: 1, green: 0.948, blue: 0.827)
    static let winterRed = Color(red: 0.69, green: 0.10, blue: 0.175)
}

struct WinterButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.title2, design: .rounded, weight: .heavy))
            .lineLimit(1).minimumScaleFactor(0.6)
            .foregroundStyle(Color.winterCream)
            .shadow(color: .black.opacity(0.26), radius: 1, y: 2)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Capsule().fill(LinearGradient(colors: [
                Color(red: 0.94, green: 0.24, blue: 0.23), Color.winterRed
            ], startPoint: .top, endPoint: .bottom)))
            .overlay(Capsule().stroke(Color.winterGold, lineWidth: 2.5))
            .overlay(Capsule().inset(by: 5).stroke(.white.opacity(0.32), style: StrokeStyle(lineWidth: 1, dash: [3, 4])))
            .background(Capsule().fill(Color(red: 0.38, green: 0.058, blue: 0.10)).offset(y: 4))
            .shadow(color: .black.opacity(0.38), radius: 6, y: 5)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
