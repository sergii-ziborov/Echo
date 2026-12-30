import SwiftUI

struct WinterHome: View {
    let book: FlightBook
    let visible: Bool
    let play: () -> Void
    let atlas: () -> Void
    let story: () -> Void
    let night: () -> Void
    let records: () -> Void
    let settings: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var lastClock: Date?
    @State private var bells = 0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let wide = w > h * 1.04
            ZStack {
                Workshop(city: book.current, active: visible && !reduced, wide: wide)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                if wide {
                    HStack(spacing: 0) {
                        dial.frame(width: min(w * 0.37, h * 0.65)).frame(width: w * 0.5)
                        VStack(spacing: max(12, h * 0.045)) {
                            title(size: min(w * 0.071, h * 0.116))
                            shortcuts(width: min(395, w * 0.41), height: h)
                        }
                        .frame(width: w * 0.5)
                    }
                } else {
                    VStack(spacing: 0) {
                        title(size: min(w * 0.146, h * 0.085))
                            .frame(height: h * 0.225)
                        Spacer(minLength: 0)
                        dial.frame(width: min(w * 0.67, h * 0.347))
                        Spacer().frame(height: h * 0.031)
                        shortcuts(width: min(w * 0.84, 410), height: h)
                        Spacer().frame(height: h * 0.026)
                    }
                }
            }
            .frame(width: w, height: h)
        }
        .overlay(alignment: .top) {
            if book.notice {
                Button { book.notice = false } label: {
                    HStack {
                        Text(book.text(
                            "Your ECHO routes are saved in History. Your winter journey starts in Rovaniemi.",
                            "Маршруты ECHO сохранены в истории. Зимнее путешествие начинается в Рованиеми."
                        ))
                        .font(.callout).multilineTextAlignment(.leading)
                        Image(systemName: "xmark.circle.fill")
                    }
                    .padding().foregroundStyle(Color.winterCream)
                    .background(Bookplate().fill(LinearGradient.velvet))
                    .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 1.6))
                    .shadow(color: .black.opacity(0.4), radius: 6, y: 4)
                }
                .frame(maxWidth: 530).padding()
                .task {
                    try? await Task.sleep(for: .seconds(8))
                    if !Task.isCancelled { book.notice = false }
                }
                .onDisappear { book.notice = false }
            }
        }
        .onChange(of: visible) { lastClock = nil }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            // Midnight can itself trigger this notification. Keep adjacent samples
            // so that the bell is not lost when that happens.
            if let lastClock, abs(lastClock.timeIntervalSinceNow) > 3 { self.lastClock = nil }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in lastClock = nil }
    }

    private func title(size: CGFloat) -> some View {
        VStack(spacing: -size * 0.14) {
            HStack(spacing: size * 0.16) {
                StoryStar(size: size * 0.36)
                Text(verbatim: "Santa’s").font(.system(size: size * 0.84, weight: .bold, design: .serif)).italic()
                StoryStar(size: size * 0.36)
            }.foregroundStyle(Color.winterGold)
            Text(verbatim: "Time Loop").font(.system(size: size, weight: .black, design: .serif))
                .tracking(-size * 0.032).foregroundStyle(Color.winterCream)
        }
        .lineLimit(1).minimumScaleFactor(0.65)
        .shadow(color: Color(red: 0.16, green: 0.115, blue: 0.15), radius: 0, y: 3)
        .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
        .accessibilityElement(children: .ignore).accessibilityLabel("Santa’s Time Loop")
    }

    private var dial: some View {
        TimelineView(.periodic(from: Date(), by: 1)) { context in
            let date = context.date
            PocketWatch(date: date, russian: book.russian, crownTurns: reduced ? 0 : bells)
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if book.decoration == 2 || book.decoration == 5 {
                        Circle().strokeBorder(book.decoration == 2 ? Color.orange.opacity(0.68) : Color.teal, lineWidth: 4)
                    }
                    if book.decoration == 6 {
                        ForEach(0..<30, id: \.self) { i in
                            Image(systemName: "star.fill").font(.system(size: 7))
                                .frame(maxHeight: .infinity, alignment: .top)
                                .rotationEffect(.degrees(Double(i) * 12)).foregroundStyle(Color.winterGold)
                        }
                    }
                }
                .animation(.easeInOut(duration: 0.85), value: bells)
                .shadow(color: .black.opacity(0.38), radius: 9, y: 10)
                .onChange(of: date, initial: true) {
                    guard visible else { lastClock = nil; return }
                    defer { lastClock = date }
                    guard let previous = lastClock else { return }
                    if let year = NewYear.crossed(from: previous, to: date), book.celebrate(year: year) {
                        bells += 1
                        WinterSound.shared.play(.midnight)
                    } else if book.ticking { WinterSound.shared.play(.tick) }
                }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func shortcuts(width: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: min(26, max(12, height * 0.027))) {
            let nightTitle = book.text("Endless Night", "Бесконечная ночь")
            let action = book.complete
                ? nightTitle
                : book.completed == 0 ? book.text("Play", "Играть") : book.text("Continue", "Продолжить")
            Button(action: play) {
                HStack(spacing: 11) {
                    StoryStar(size: 13)
                    Text(action).font(.system(.title2, design: .rounded, weight: .heavy))
                        .lineLimit(1).minimumScaleFactor(0.70)
                    StoryStar(size: 13)
                }.frame(minHeight: 45)
            }
            .buttonStyle(WinterButton()).frame(width: max(190, width * (book.complete ? 0.95 : 0.79)))
                .accessibilityHint(book.complete ? book.text("View flight details", "Узнать правила полёта") : book.name(book.current))
            HStack(spacing: 0) {
                shortcut("map.fill", book.text("Travel album", "Альбом"), atlas)
                shortcut("book.fill", book.text("Santa’s story", "Сказка Санты"), story)
                if !book.complete {
                    shortcut("infinity", nightTitle, night, locked: !book.nightUnlocked)
                        .accessibilityValue(book.nightUnlocked ? "" : book.text("Locked", "Пока закрыто"))
                }
                shortcut("trophy.fill", book.text("Records", "Рекорды"), records)
                shortcut("gearshape.fill", book.text("Settings", "Настройки"), settings)
            }
        }.frame(width: width)
    }

    private func shortcut(_ icon: String, _ title: String, _ action: @escaping () -> Void, locked: Bool = false) -> some View {
        Button(action: action) {
            StoryCoin(symbol: icon, size: 49)
                .overlay(alignment: .bottomTrailing) {
                    if locked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11, weight: .bold)).foregroundStyle(Color.polarNight)
                            .frame(width: 20, height: 20).background(LinearGradient.brass, in: Circle())
                            .shadow(radius: 2, y: 1).offset(x: 3, y: 3)
                    }
                }
                .frame(maxWidth: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(title)
    }
}

/// Opening the dial never spends a checkpoint. Only a deliberate launch
/// moves the saved visit into flight.
struct NightBriefing: View {
    let book: FlightBook
    let finale: Bool
    let back: () -> Void
    let journey: () -> Void
    let album: () -> Void
    let start: () -> Void
    let resume: (NightVisit) -> Void
    @State private var replacing = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        StoryPage(book.text("Endless Night", "Бесконечная ночь"),
                  backLabel: book.text("Home", "Главная"), back: back, singleLineTitle: !typeSize.isAccessibilitySize) {
            VStack(spacing: 18) {
                dial
                StoryPanel {
                    VStack(spacing: 13) {
                        if book.nightUnlocked { departure } else { progress }
                        let limit = City.nightSpeedPercent(at: Int.max)
                        Text(book.text("Every gift counts. The flight speeds up every three cities, up to \(limit)%. One crash ends the run. No rewinds.",
                                       "Каждый подарок идёт в зачёт. Скорость растёт каждые три города до \(limit)%. Первая авария завершает серию. Отмотки нет."))
                            .font(.system(.callout, design: .rounded)).foregroundStyle(Color.snowBlue)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                actions
            }
            .multilineTextAlignment(.center).frame(maxWidth: 450)
        }
    }

    private var dial: some View {
        ZStack {
            Circle().fill(LinearGradient.velvet)
                .overlay(Circle().strokeBorder(LinearGradient.brass, lineWidth: 2))
                .shadow(color: .black.opacity(0.4), radius: 6, y: 5)
            ForEach(City.all.indices, id: \.self) { i in
                let lit = book.nightUnlocked || i < book.completed
                Capsule().fill(lit ? Color.winterGold : Color.snowBlue.opacity(0.28))
                    .frame(width: 3, height: i.isMultiple(of: 5) ? 11 : 6)
                    .offset(y: -54).rotationEffect(.degrees(360 * Double(i) / Double(City.all.count)))
                    .shadow(color: lit ? Color.orange.opacity(0.8) : .clear, radius: 3)
            }
            StoryCoin(symbol: book.nightUnlocked ? "infinity" : "lock.fill", size: 86, red: finale)
            if finale {
                StoryStar(size: 32).offset(x: 48, y: -38)
                StoryStar(size: 20).offset(x: -50, y: 31)
            }
        }
        .frame(width: 128, height: 128).accessibilityHidden(true)
    }

    private var progress: some View {
        StoryPanel(paper: true, frost: false) {
            VStack(spacing: 9) {
                Text(book.text("Complete every city in Journey to unlock this flight.",
                               "Пройдите все города в Путешествии, чтобы открыть этот режим."))
                    .font(.system(.headline, design: .rounded, weight: .bold))
                JourneyMeter(completed: book.completed)
                Text(book.text("Cities", "Города") + "  \(book.completed) / \(City.all.count)")
                    .font(.system(.subheadline, design: .rounded, weight: .bold)).monospacedDigit()
            }
        }
    }

    private var departure: some View {
        let depth = book.checkpoint?.index ?? 0
        let city = City.endless(depth: depth)
        let level = City.nightLevel(at: depth)
        let speed = City.nightSpeedPercent(at: depth)
        return VStack(spacing: 9) {
            if finale {
                Text(book.text("All \(City.all.count) cities are lit!", "Все \(City.all.count) городов сияют!"))
                    .font(.system(.headline, design: .rounded, weight: .heavy)).foregroundStyle(Color.winterGold)
                Text(book.text("Tilly has wound the watch for a night without end.",
                               "Тилли завела часы ещё раз. Теперь ночь может длиться вечно."))
                    .font(.system(.callout, design: .serif)).italic()
            }
            StoryHeading(title: book.name(city))
            Text(book.text("Level \(level)  ·  Speed \(speed)%", "Уровень \(level)  ·  Скорость \(speed)%"))
                .font(.system(.headline, design: .rounded, weight: .bold))
            if let saved = book.checkpoint {
                Label(book.text("Saved gifts", "Подарков в серии") + "  \(saved.score)", systemImage: "gift.fill")
                    .foregroundStyle(Color.winterGold)
            } else if book.endlessBest > 0 {
                Label(book.text("Best", "Рекорд") + "  \(book.endlessBest)", systemImage: "trophy.fill")
                    .foregroundStyle(Color.winterGold)
            }
        }
    }

    @ViewBuilder private var actions: some View {
        if let saved = book.checkpoint {
            Button(book.text("Continue", "Продолжить")) { resume(saved) }
                .buttonStyle(StoryButtonStyle())
            Button(book.text("Start over", "Начать заново")) { replacing = true }
                .buttonStyle(StoryButtonStyle(secondary: true))
                .confirmationDialog(book.text("End the saved run with \(saved.score) gifts?",
                                              "Завершить сохранённую серию? Подарков в ней — \(saved.score)."),
                                    isPresented: $replacing, titleVisibility: .visible) {
                    Button(book.text("End run and start over", "Завершить и начать заново"), role: .destructive, action: start)
                    Button(book.text("Cancel", "Отмена"), role: .cancel) {}
                }
        } else if book.nightUnlocked {
            Button(book.text("Start the night", "Начать ночь"), action: start)
                .buttonStyle(StoryButtonStyle())
            if finale {
                Button(book.text("Open the album", "Открыть альбом"), action: album)
                    .buttonStyle(StoryButtonStyle(secondary: true))
            }
        } else {
            Button(book.text("Play Journey", "В путешествие"), action: journey)
                .buttonStyle(StoryButtonStyle())
        }
    }
}

private struct Workshop: View {
    let city: City
    let active: Bool
    let wide: Bool

    // The workshop sees the team in profile. Crop this column only once,
    // outside the animation callback, and reuse its frames for every pair.
    private static func profile(_ name: String, frames: Int) -> [Image] {
        guard let atlas = UIImage(named: name)?.cgImage else {
            assertionFailure("Missing flight atlas \(name)")
            return Array(repeating: Image(uiImage: UIImage()), count: frames)
        }
        let cell = atlas.width / 19
        return (0..<frames).map { frame in
            let rect = CGRect(x: 9 * cell, y: frame * cell, width: cell, height: cell)
            guard let image = atlas.cropping(to: rect) else {
                assertionFailure("Invalid flight frame \(name) \(frame)")
                return Image(uiImage: UIImage())
            }
            return Image(decorative: image, scale: 1)
        }
    }
    private static let deer = profile("flightDeer", frames: 12)
    private static let leader = profile("flightLeader", frames: 12)
    private static let chassis = profile("flightChassis", frames: 1)[0]
    private static let cargo = profile("flightCargo", frames: 1)[0]
    private static let driver = profile("flightDriver", frames: 10)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let top = h * (wide ? 0.64 : 0.515)
            ZStack {
                LinearGradient(colors: [Color(red: 0.047, green: 0.115, blue: 0.242),
                                        Color(red: 0.116, green: 0.307, blue: 0.423),
                                        Color(red: 0.522, green: 0.721, blue: 0.793)],
                               startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.60))
                WinterStarlight().frame(width: w, height: top)
                    .position(x: w / 2, y: top / 2).opacity(0.76)
                mountains.frame(height: top).position(x: w / 2, y: top / 2)
                if let landmark = UIImage(named: String(format: "city%02da", city.number)) {
                    Image(uiImage: landmark).resizable().scaledToFit()
                        .frame(width: min(w * 0.39, h * 0.24)).position(x: w * 0.70, y: top * 0.715)
                }
                outdoor(w: w, h: top)
                let village = max(w * 1.12, h * 0.49)
                Image(uiImage: UIImage(named: "village") ?? UIImage()).resizable().scaledToFit().frame(width: village)
                    .position(x: w * 0.5, y: top - min(village * 0.13, top * 0.18))
                HStack(spacing: 0) {
                    ForEach(0..<2, id: \.self) { edge in
                        if edge == 1 { Spacer() }
                        Rectangle()
                            .fill(LinearGradient(colors: [.black.opacity(0.70), Color(red: 0.46, green: 0.21, blue: 0.12),
                                                           Color(red: 0.20, green: 0.09, blue: 0.07)],
                                                 startPoint: edge == 0 ? .leading : .trailing,
                                                 endPoint: edge == 0 ? .trailing : .leading))
                            .frame(width: min(16, w * 0.029))
                    }
                }
                .frame(width: w, height: top).position(x: w / 2, y: top / 2)
                desk.frame(height: h - top).position(x: w * 0.5, y: (h + top) / 2)
                if !wide && h > 645 {
                    Cocoa(active: active).frame(width: w * 0.18, height: w * 0.20).position(x: w * 0.071, y: top + 14)
                    Mitten(active: active).frame(width: w * 0.16, height: top * 0.67)
                        .position(x: w * 0.93, y: top * 0.37)
                }
                PineBoughs()
                LinearGradient(colors: [.black.opacity(0.17), .clear, .clear, .black.opacity(0.17)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .frame(width: w, height: h).clipped()
        }
    }

    private var mountains: some View {
        Canvas { c, size in
            for j in 0..<3 {
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: size.height))
                for i in 0...60 {
                    let x = Double(i) / 60
                    let y = 0.623 + Double(j) * 0.08 + sin(x * 6 + Double(j)) * 0.052 + sin(x * 17 + Double(j)) * 0.03
                    ridge.addLine(to: CGPoint(x: size.width * x, y: size.height * y))
                }
                ridge.addLine(to: CGPoint(x: size.width, y: size.height))
                ridge.closeSubpath()
                c.fill(ridge, with: .color(j == 1 ? Color.winterInk.opacity(0.38) : .white.opacity(0.19)))
            }
        }
    }

    private func outdoor(w: CGFloat, h: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: !active)) { frame in
            let t = frame.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000)
            Canvas { c, _ in
                for i in 0..<90 {
                    let speed = Double((i * 13) % 23 + 7)
                    let x = (Double(i * 113) + t * 7 + 4 * sin(t + Double(i))).truncatingRemainder(dividingBy: w + 8)
                    let y = (Double(i * 77) + t * speed).truncatingRemainder(dividingBy: h)
                    let diameter = 0.9 + Double(i % 4) * 0.67
                    c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: diameter, height: diameter)),
                           with: .color(.white.opacity(0.3 + Double(i % 5) * 0.12)))
                }
                let scale = min(0.44, max(0.26, min(w / 1220, h / 1120)))
                let progress = (t / 20).truncatingRemainder(dividingBy: 1)
                let x = active ? -336 * scale + progress * (w + 460 * scale) : w * 0.3
                let phase = active ? t * 3 * .pi : 0
                let y = Self.altitude(x: x, w: w, h: h) + scale * 2.8 * sin(phase - 0.7)
                for i in 1...9 {
                    let left = x - scale * (44 + Double(i * 14))
                    let diameter = i.isMultiple(of: 3) ? 5.0 : 2.5
                    let trail = Self.altitude(x: left, w: w, h: h) + scale * 19
                    let box = CGRect(x: left, y: trail + sin(Double(i) + t) * 2, width: diameter, height: diameter)
                    c.fill(Glimmer().path(in: box), with: .color(.winterGold.opacity(1 - Double(i) * 0.085)))
                }
                drawTeam(in: &c, center: CGPoint(x: x, y: y), scale: scale, phase: phase,
                         size: CGSize(width: w, height: h))
            }
        }
    }

    private static func altitude(x: CGFloat, w: CGFloat, h: CGFloat) -> CGFloat {
        h * (0.533 + 0.032 * sin(2 * .pi * x / max(1, w) - 0.7))
    }

    private func drawTeam(in canvas: inout GraphicsContext, center: CGPoint, scale: CGFloat,
                          phase: Double, size: CGSize) {
        func pose(_ frames: [Image], _ angle: Double) -> Image {
            let cycle = angle / (2 * .pi)
            return frames[Int((cycle - floor(cycle)) * Double(frames.count)) % frames.count]
        }
        // Every row passes through the same rise in the sky in turn.
        // The staggered stride adds a short, independent suspension phase.
        let strides = (0...8).map { FlightHarness.stride($0, phase: phase) }
        let positions: [CGPoint] = strides.enumerated().map { i, step in
            let side = i == 8 ? 0.0 : (i.isMultiple(of: 2) ? -1.0 : 1.0)
            let x = center.x + scale * (87 + Double(i / 2) * 49 + side * 3 + 2 * sin(step))
            let y = Self.altitude(x: x, w: size.width, h: size.height)
            return CGPoint(x: x, y: y + scale * (side * 21 - 4.1 * cos(step)))
        }
        var traces = Path()
        for side in 0...1 {
            var a = CGPoint(x: center.x + scale * 44, y: center.y + scale * (side == 0 ? -6.3 : 12.7))
            traces.move(to: a)
            for row in 0...4 {
                let i = min(8, row * 2 + side)
                let b = CGPoint(x: positions[i].x + 6 * scale, y: positions[i].y + 2 * scale)
                let sag = scale * (5 + 2 * sin(strides[i] - 0.6))
                traces.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 + sag))
                a = b
            }
        }
        canvas.stroke(traces, with: .color(.brown), lineWidth: 3.7 * scale)
        canvas.stroke(traces, with: .color(.winterGold), lineWidth: 2.1 * scale)
        for i in positions.indices {
            let width = FlightHarness.width(i) * scale
            let rect = CGRect(x: positions[i].x - width / 2, y: positions[i].y - width / 2,
                              width: width, height: width)
            canvas.draw(pose(i == 8 ? Self.leader : Self.deer, strides[i]), in: rect)
        }
        let hull = CGRect(x: center.x - 67 * scale, y: center.y - 67 * scale, width: 134 * scale, height: 134 * scale)
        canvas.draw(Self.chassis, in: hull)
        canvas.draw(Self.cargo, in: hull)
        canvas.draw(pose(Self.driver, phase - 0.7), in: hull)
    }

    private var desk: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.50, green: 0.245, blue: 0.157),
                                    Color(red: 0.29, green: 0.13, blue: 0.109),
                                    Color(red: 0.14, green: 0.055, blue: 0.074)], startPoint: .top, endPoint: .bottom)
            Canvas { context, size in
                for index in 0..<78 {
                    let y = size.height * Double(index) / 78
                    let offset = sin(Double(index) * 49) * 5
                    var grain = Path()
                    grain.move(to: CGPoint(x: 0, y: y))
                    grain.addCurve(to: CGPoint(x: size.width, y: y + offset),
                                   control1: CGPoint(x: size.width / 3, y: y + offset * 3),
                                   control2: CGPoint(x: size.width * 0.74, y: y - offset))
                    context.stroke(grain, with: .color(index % 13 == 0 ? .black.opacity(0.22) : .winterGold.opacity(0.052)),
                                   lineWidth: index % 13 == 0 ? 2.5 : 0.8)
                }
            }
            RadialGradient(colors: [.orange.opacity(0.12), .clear], center: .top, startRadius: 12, endRadius: 265)
            HStack(spacing: 0) {
                SnowRidge().fill(LinearGradient(colors: [Color.white, .snowBlue], startPoint: .top, endPoint: .bottom))
                    .frame(width: 109, height: 13).offset(y: -6)
                Spacer()
                SnowRidge().fill(Color.snowBlue).frame(width: 61, height: 9).offset(y: -4)
            }
            Rectangle().fill(.black.opacity(0.23)).frame(height: 4)
            Rectangle().fill(Color.winterGold.opacity(0.44)).frame(height: 3).offset(y: 6)
        }
    }
}

private struct Mitten: View {
    let active: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: !active)) { frame in
            VStack(spacing: -2) {
                Rectangle().fill(Color.winterGold).frame(width: 1.7)
                StoryArt("mitten").frame(width: 56, height: 56)
                    .rotationEffect(.degrees(180))
            }
            .rotationEffect(.degrees(6 + 3 * sin(frame.date.timeIntervalSinceReferenceDate * 1.4)), anchor: .top)
            .shadow(color: .black.opacity(0.42), radius: 4, y: 3)
        }
    }
}

private struct Cocoa: View {
    let active: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: !active)) { frame in
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    let progress = (frame.date.timeIntervalSinceReferenceDate * 0.36 + Double(i) / 3)
                        .truncatingRemainder(dividingBy: 1)
                    Ellipse().fill(.white.opacity(0.37 * (1 - progress))).blur(radius: 4)
                        .frame(width: 15 + 16 * progress, height: 12 + 22 * progress)
                        .offset(x: 8 * sin(progress * 5), y: -25 - 49 * progress)
                }
                Circle().stroke(Color.winterCream, lineWidth: 6).frame(width: 24).offset(x: 24)
                RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [.winterCream, .orange],
                                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 49, height: 44)
                Ellipse().fill(.brown).frame(width: 48, height: 12)
                    .overlay(Ellipse().stroke(Color.winterCream, lineWidth: 4)).offset(y: -20)
                Image(systemName: "snowflake").foregroundStyle(Color.winterRed).font(.system(size: 20, weight: .bold))
            }
        }
    }
}
