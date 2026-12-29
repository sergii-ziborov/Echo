import SwiftUI
import AVFoundation

/// The prologue is outside FlightWorld. A saved visit and Endless Night always
/// bypass autoplay. Replaying the film from the book never starts a flight.
enum MinuteScreening: Equatable {
    case prologue(City)
    case replay

    static func automatic(seen: Bool, restoring: Bool, reduced: Bool, voiceOver: Bool) -> Bool {
        !seen && !restoring && !reduced && !voiceOver
    }
}

struct MinuteLine: Equatable {
    let start, end: Double
    let tilly: Bool
    let en, ru: String

    static let script: [MinuteLine] = [
        .init(start: 0.38, end: 2.70, tilly: true, en: "Santa! One minute\nto midnight!", ru: "Санта! До полуночи\nминута!"),
        .init(start: 2.75, end: 4.99, tilly: true, en: "And we still have\nthirty towns to go!", ru: "А у нас ещё\nтридцать городов!"),
        .init(start: 5.18, end: 6.88, tilly: false, en: "Tilly, hand me the end\nof that minute.", ru: "Тилли, дай-ка мне\nкончик этой минуты."),
        .init(start: 6.95, end: 8.09, tilly: true, en: "What for?", ru: "Зачем?"),
        .init(start: 8.14, end: 9.83, tilly: false, en: "Let’s tie it\nin a little loop.", ru: "Завяжем её\nв петельку."),
        .init(start: 11.76, end: 14.14, tilly: true, en: "Santa, someone’s\nfollowing you!", ru: "Санта, за тобой\nкто-то летит!"),
        .init(start: 14.21, end: 16.83, tilly: false, en: "It’s me, Tilly.\nA few seconds ago.", ru: "Это я, Тилли.\nПару секунд назад.")
    ]
    static func active(at time: Double) -> MinuteLine? { script.first { $0.start <= time && time < $0.end } }
}

private final class MinuteLayer: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var display: AVPlayerLayer { layer as! AVPlayerLayer }
}

private struct MinuteSurface: UIViewRepresentable {
    let player: AVPlayer
    func makeUIView(context: Context) -> MinuteLayer {
        let view = MinuteLayer()
        view.display.videoGravity = .resizeAspect
        view.display.player = player
        return view
    }
    func updateUIView(_ view: MinuteLayer, context: Context) {}
    static func dismantleUIView(_ view: MinuteLayer, coordinator: ()) { view.display.player = nil }
}

enum MinuteFilm {
    static let seconds = 17.0
    enum MissingMedia: Error { case invalidTrack }

    // Music and foley are separate so both audio switches still work offline.
    @MainActor
    static func item(music: Bool, sound: Bool) async throws -> AVPlayerItem {
        let edit = AVMutableComposition()
        func add(_ name: String, _ fileType: String, _ type: AVMediaType) async throws {
            guard let url = Bundle.main.url(forResource: name, withExtension: fileType) else {
                throw MissingMedia.invalidTrack
            }
            let asset = AVURLAsset(url: url)
            guard let source = try await asset.loadTracks(withMediaType: type).first,
                  let track = edit.addMutableTrack(withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid)
            else { throw MissingMedia.invalidTrack }
            let range = try await source.load(.timeRange)
            guard abs(range.duration.seconds - seconds) < 0.1 else { throw MissingMedia.invalidTrack }
            try track.insertTimeRange(range, of: source, at: .zero)
        }
        try await add("Minute", "mp4", .video)
        if music { try await add("minute-music", "m4a", .audio) }
        if sound { try await add("minute-effects", "m4a", .audio) }
        return AVPlayerItem(asset: edit)
    }
}

struct MinuteCinema: View {
    let book: FlightBook
    let finish: () -> Void

    @State private var player = AVPlayer()
    @State private var paused = false
    @State private var done = false
    @State private var caption: MinuteLine?
    @State private var ready = false
    // The movie task may start before the very first scene activation.
    // Keep the live phase in shared state across asynchronous track loading.
    @State private var active = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ZStack {
            Color.polarNight.ignoresSafeArea()
            GeometryReader { geo in
                let w = min(geo.size.width, geo.size.height * 9 / 16)
                let height = w * 16 / 9
                ZStack {
                    if !ready { StoryArt("TillyPortrait") }
                    MinuteSurface(player: player).accessibilityHidden(true)
                    if let caption {
                        VStack(spacing: 0) {
                            Spacer()
                            VStack(spacing: w * 0.012) {
                                HStack(spacing: 10) {
                                    StoryStar(size: w * 0.024)
                                    Text(caption.tilly ? book.text("TILLY", "ТИЛЛИ") : book.text("SANTA", "САНТА"))
                                        .font(.system(size: w * 0.032, weight: .heavy, design: .rounded))
                                        .tracking(w * 0.005).foregroundStyle(Color.winterGold)
                                    StoryStar(size: w * 0.024)
                                }
                                Text(book.russian ? caption.ru : caption.en)
                                    .font(.system(size: w * 0.059, weight: .bold, design: .serif))
                                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                                    .foregroundStyle(Color.winterCream).padding(.horizontal, 10)
                            }
                            .shadow(color: .black, radius: 4, y: 2)
                            .padding(.bottom, height * 0.084).padding(.top, height * 0.095)
                            .frame(maxWidth: .infinity)
                            .background(LinearGradient(colors: [.clear, Color.polarNight.opacity(0.78), Color.polarNight.opacity(0.91)], startPoint: .top, endPoint: .bottom))
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .frame(width: w, height: height)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }.ignoresSafeArea()
            VStack {
                HStack {
                    Button {
                        paused.toggle()
                        sync()
                    } label: {
                        StoryCoin(symbol: paused ? "play.fill" : "pause.fill")
                    }.accessibilityLabel(paused ? book.text("Resume", "Продолжить") : book.text("Pause", "Пауза"))
                    Spacer()
                    Button(action: complete) {
                        Label(book.text("Skip", "Пропустить"), systemImage: "forward.end.fill")
                            .font(.subheadline.bold()).padding(.horizontal, 16).frame(minHeight: 44)
                            .foregroundStyle(Color.winterCream)
                            .background(LinearGradient.velvet, in: Capsule())
                            .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.5))
                    }
                }.buttonStyle(.plain).padding(.horizontal, 16).padding(.top, 10)
                Spacer()
            }
        }
        .statusBarHidden()
        .onChange(of: phase, initial: true) {
            active = phase == .active
            sync()
        }
        .onDisappear { player.pause(); player.replaceCurrentItem(with: nil) }
        .accessibilityAction(.escape, complete)
        .task { await run() }
    }

    private func sync() {
        if active && !paused && !done && player.currentItem != nil { player.play() } else { player.pause() }
    }
    private func complete() {
        guard !done else { return }
        done = true
        player.pause()
        finish()
    }

    private func run() async {
        do {
            let item = try await MinuteFilm.item(music: book.music, sound: book.sound)
            try Task.checkCancellation()
            guard !done else { return }
            player.volume = Float(book.volume) * 0.7
            player.replaceCurrentItem(with: item)
            sync()
            var idle = 0
            var last = -1.0
            while !done {
                try await Task.sleep(for: .milliseconds(45))
                if !active || paused { continue }
                let now = player.currentTime().seconds
                if item.status == .failed || now >= MinuteFilm.seconds - 0.035 { complete(); return }
                if now.isFinite && now > last {
                    idle = 0
                    last = now
                    if !ready && now > 0 { ready = true }
                    let next = MinuteLine.active(at: now)
                    if caption != next { caption = next }
                } else {
                    idle += 1
                    if idle == 15 && player.timeControlStatus == .paused { sync() }
                    if idle >= 100 { complete(); return }
                }
            }
        } catch {
            if !Task.isCancelled { complete() }
        }
    }
}
