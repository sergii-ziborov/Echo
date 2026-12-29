import SwiftUI
import SpriteKit

struct WinterAtlas: View {
    let book: FlightBook
    let back: () -> Void
    let play: (City) -> Void
    let story: () -> Void
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var page: Int
    @State private var selection: Int
    @State private var postcard: City?
    @State private var showRewards = false
    @State private var previewed = false

    init(book: FlightBook, start: Int, back: @escaping () -> Void, play: @escaping (City) -> Void, story: @escaping () -> Void) {
        self.book = book
        self.back = back
        self.play = play
        self.story = story
        _page = State(initialValue: (start - 1) / 5)
        _selection = State(initialValue: start - 1)
    }

    private var city: City { City.all[selection] }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 700
            VStack(spacing: 7) {
                StoryHeader(title: book.text("Travel album", "Альбом"), backLabel: book.text("Home", "Главная"),
                            back: back, trailingIcon: "gift.fill", trailingLabel: book.text("Keepsakes", "Сувениры"),
                            trailingAction: { showRewards = true })
                Button(action: story) {
                    HStack(spacing: 10) {
                        Image(systemName: "book.fill")
                        Text(book.text("One More Minute", "Ещё одна минута"))
                            .font(.system(.headline, design: .serif, weight: .bold)).lineLimit(1).minimumScaleFactor(0.64)
                        Image(systemName: "play.circle.fill")
                    }
                    .foregroundStyle(Color.winterCream).padding(.horizontal, 21)
                    .frame(minHeight: 44).background(LinearGradient.velvet, in: Capsule())
                    .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.3))
                }
                .buttonStyle(.plain)
                .accessibilityHint(book.text("Read the story or replay the film", "Прочитать сказку или посмотреть мультфильм"))
                if voiceOver || dynamicType.isAccessibilitySize {
                    accessibleCities
                    actions
                } else if wide {
                    HStack(spacing: 12) {
                        pages.frame(maxWidth: .infinity)
                        VStack(spacing: 19) {
                            albumCard
                            actions
                        }.frame(maxWidth: .infinity)
                    }.padding(.horizontal, 19).frame(maxWidth: 1140)
                } else {
                    pages
                    actions
                }
            }.frame(width: geo.size.width, height: geo.size.height)
        }
        .background { StoryLandscape() }
        .statusBarHidden()
        .fullScreenCover(item: $postcard) { WinterPostcard(book: book, city: $0) }
        .fullScreenCover(isPresented: $showRewards) { Keepsakes(book: book) }
        .onAppear {
            #if DEBUG
            guard !previewed else { return }
            previewed = true
            if CommandLine.arguments.contains("-postcard"), book.record(city) != nil { postcard = city }
            if CommandLine.arguments.contains("-keepsakes") { showRewards = true }
            #endif
        }
    }

    private var accessibleCities: some View {
        ScrollView {
            LazyVStack(spacing: 11) {
                ForEach(City.all.filter { book.isOpen($0) }) { entry in
                    Button { selection = entry.number - 1 } label: {
                        Label(book.name(entry), systemImage: entry.number <= book.completed ? "checkmark.seal" : "mappin")
                    }
                    .buttonStyle(StoryButtonStyle(secondary: entry.number != selection + 1))
                    .accessibilityAddTraits(selection == entry.number - 1 ? .isSelected : [])
                }
            }.padding(.horizontal, 18).padding(.vertical, 9)
        }
    }

    private var albumCard: some View {
        CityCard(city: city)
            .aspectRatio(2 / 3, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay {
                if !book.isOpen(city) {
                    Color.winterInk.opacity(0.67)
                    StoryCoin(symbol: "lock.fill")
                }
            }
            .padding(10).background(LinearGradient.paper, in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(LinearGradient.brass, lineWidth: 2))
            .rotationEffect(.degrees(1.5)).shadow(radius: 7, y: 5)
            .padding(.horizontal, 11)
    }

    private var pages: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(0..<6, id: \.self) { p in
                    AtlasPaper(book: book, index: p, selection: $selection)
                        .padding(.horizontal, 18).padding(.vertical, 10).tag(p)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: page) {
                if selection / 5 != page { selection = min(page * 5 + 4, max(page * 5, book.completed)) }
            }
            HStack(spacing: 12) {
                ForEach(0..<6, id: \.self) { index in
                    if page == index { StoryStar(size: 17) }
                    else { Circle().fill(Color.snowBlue.opacity(0.56)).frame(width: 6, height: 6) }
                }
            }.frame(height: 22).accessibilityHidden(true)
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 9) {
                if book.record(city)?.clean != nil { JourneySeal() }
                Text(book.name(city)).font(.system(.title, design: .serif, weight: .heavy))
                    .lineLimit(1).minimumScaleFactor(0.55).shadow(color: .black.opacity(0.73), radius: 3, y: 2)
            }
            if book.isOpen(city) {
                HStack(spacing: 12) {
                    if city.number <= book.completed {
                        Button { postcard = city } label: {
                            StoryCoin(symbol: "photo.on.rectangle.angled", size: 52)
                        }.buttonStyle(.plain).accessibilityLabel(book.text("View postcard", "Посмотреть открытку"))
                    }
                    Button { play(city) } label: {
                        Text(city.number <= book.completed ? book.text("Replay", "Повторить") : book.text("Play", "Играть"))
                    }.buttonStyle(StoryButtonStyle()).frame(maxWidth: 240)
                }
            } else {
                Label(book.text("Locked", "Закрыто"), systemImage: "lock.fill").font(.headline)
                    .padding(.horizontal, 24).frame(height: 53).foregroundStyle(Color.winterGold)
                    .background(Color.polarNight.opacity(0.79), in: Capsule())
            }
        }.frame(maxWidth: .infinity).padding(.horizontal, 18).padding(.bottom, 18)
            .foregroundStyle(Color.winterCream)
    }
}

private struct AtlasPaper: View {
    let book: FlightBook
    let index: Int
    @Binding var selection: Int
    private let route: [CGPoint] = [
        CGPoint(x: 0.24, y: 0.218), CGPoint(x: 0.742, y: 0.20),
        CGPoint(x: 0.50, y: 0.50), CGPoint(x: 0.245, y: 0.785), CGPoint(x: 0.755, y: 0.767)
    ]

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let side = min(size.width * 0.302, size.height * 0.237)
            let points = route.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
            ZStack {
                Bookplate().fill(Color.oldGold).offset(y: 5)
                Bookplate().fill(Color.winterCream).offset(y: 2.5)
                Bookplate().fill(LinearGradient.paper)
                Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 2)
                Bookplate().inset(by: 7).stroke(Color.oldGold.opacity(0.46), lineWidth: 1)
                AtlasInk(points: points)
                CompassRose().frame(width: side * 0.51, height: side * 0.51)
                    .position(x: size.width * 0.834, y: size.height * 0.48)
                StoryArt("sleigh").frame(width: side * 0.52).rotationEffect(.degrees(-18))
                    .shadow(color: .brown.opacity(0.36), radius: 2, y: 2)
                    .position(x: size.width * 0.18, y: size.height * 0.474)
                ForEach(0..<5, id: \.self) { i in
                    let item = City.all[index * 5 + i]
                    Button { selection = item.number - 1 } label: {
                        stamp(item, side: side)
                    }.buttonStyle(.plain)
                        .position(points[i]).accessibilityLabel(book.name(item))
                }
                Text(String(format: "%02d   /   06", index + 1))
                    .font(.system(.caption2, design: .serif, weight: .bold)).tracking(1.5)
                    .foregroundStyle(Color.letterInk.opacity(0.75))
                    .frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 12)
            }.shadow(color: .black.opacity(0.28), radius: 7, y: 3)
        }
    }

    private func stamp(_ city: City, side: CGFloat) -> some View {
        let selected = selection + 1 == city.number
        let open = book.isOpen(city)
        let done = book.record(city) != nil
        return ZStack {
            if open {
                ZStack {
                    Circle().fill(LinearGradient(colors: [.polarNight, .storyBlue, .snowBlue],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    Circle().fill(Color.winterGold).frame(width: side * 0.21).offset(x: side * 0.19, y: -side * 0.23)
                    Ellipse().fill(Color.snowBlue).frame(width: side * 1.3, height: side * 0.49).offset(y: side * 0.43)
                    StoryArt(String(format: "city%02da", city.number))
                        .frame(width: side * 0.78, height: side * 0.78)
                        .shadow(color: .black.opacity(0.37), radius: 1.5, y: 2)
                    StoryArt(city.warm ? "sunlit" : "lit2").frame(width: side * 0.43)
                        .offset(x: -side * 0.25, y: side * 0.21)
                    StoryStar(size: 9).offset(x: -side * 0.23, y: -side * 0.28)
                }.frame(width: side, height: side).clipShape(Circle())
                Circle().strokeBorder(LinearGradient.brass, lineWidth: 3)
                if !done {
                    Image(systemName: "flame.fill").foregroundStyle(Color.winterGold)
                        .font(.system(size: 13)).padding(5).background(Color.holly, in: Circle())
                        .shadow(color: .orange, radius: 4)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            } else {
                Circle().fill(Color.winterCream.opacity(0.79))
                StoryArt(String(format: "city%02da", city.number))
                    .saturation(0.25).opacity(0.48).padding(side * 0.125)
                Circle().strokeBorder(Color.oldGold.opacity(0.58), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                Image(systemName: "lock.fill").font(.system(size: side * 0.157)).foregroundStyle(Color.winterCream)
                    .padding(5).background(Color.letterInk.opacity(0.84), in: Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
            if selected { Circle().stroke(Color.holly, lineWidth: 3).padding(-4) }
            if book.record(city)?.clean != nil {
                JourneySeal().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
            Text(String(format: "%02d", city.number)).font(.caption.bold().monospacedDigit())
                .foregroundStyle(open ? Color.winterCream : Color.letterInk)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(open ? Color.winterRed : Color.winterCream, in: Capsule())
                .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.1))
                .offset(y: side * 0.46)
        }.frame(width: side, height: side).shadow(color: .brown.opacity(0.23), radius: 2, y: 2)
    }
}

private struct AtlasInk: View {
    let points: [CGPoint]
    var body: some View {
        Canvas { context, size in
            // Etched contour lines and a broken red thread through this chapter.
            for i in 0..<7 {
                var mark = Path()
                for j in 0...46 {
                    let t = CGFloat(j) / 46
                    let y = size.height * (0.29 + 0.038 * Double(i) + sin(t * 10 + Double(i) * 0.1) * 0.087)
                    let point = CGPoint(x: 10 + (size.width - 20) * t, y: y)
                    if j == 0 { mark.move(to: point) } else { mark.addLine(to: point) }
                }
                context.stroke(mark, with: .color(Color.oldGold.opacity(0.115)), lineWidth: 0.85)
            }
            for i in 0..<25 {
                let x = Double((i * 83) % 251) / 251
                let y = Double((i * 149) % 173) / 173
                let rect = CGRect(x: 15 + x * (size.width - 35), y: 14 + y * (size.height - 35), width: 7, height: 9)
                context.fill(Glimmer().path(in: rect), with: .color(.oldGold.opacity(0.33)))
            }
            var line = Path()
            line.move(to: points[0])
            for i in 1..<5 {
                let a = points[i - 1], b = points[i]
                let dy = size.height * (i.isMultiple(of: 2) ? -0.11 : 0.09)
                let cx = (a.x + b.x) * 0.5 + (i == 2 ? -size.width * 0.22 : 0)
                line.addQuadCurve(to: b, control: CGPoint(x: cx, y: (a.y + b.y) / 2 + dy))
            }
            context.stroke(line, with: .color(Color.holly.opacity(0.72)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 6]))
        }.allowsHitTesting(false)
    }
}

private struct CompassRose: View {
    var body: some View {
        ZStack {
            Circle().stroke(Color.oldGold.opacity(0.71), lineWidth: 1)
            Circle().inset(by: 4).stroke(Color.oldGold.opacity(0.78), style: StrokeStyle(lineWidth: 2, dash: [1, 3]))
            Glimmer().fill(Color.oldGold.opacity(0.55)).rotationEffect(.degrees(45)).padding(7)
            Glimmer().fill(Color.holly.opacity(0.71)).padding(2)
            Circle().fill(Color.winterGold).frame(width: 6, height: 6)
        }.rotationEffect(.degrees(19)).accessibilityHidden(true)
    }
}

/// Replay the same finale that followed the last delivery. This small scene
/// owns no physics, input, save transaction or Game Center connection.
private struct PostcardLights: View {
    let city: City
    @State private var scene: SKScene?
    var body: some View {
        ZStack {
            if let scene {
                SpriteView(scene: scene, preferredFramesPerSecond: 24, options: [.allowsTransparency])
            }
        }
        .onAppear {
            let item = SKScene(size: TownPainting.size)
            item.scaleMode = .aspectFill
            item.backgroundColor = .clear
            let foreground = SKNode()
            foreground.position = CGPoint(x: item.size.width / 2 - 500, y: item.size.height / 2 - 750)
            item.addChild(foreground)
            TownPainting.installBridges(city, on: foreground)
            CityFinale.animate(city, in: foreground, center: TownPainting.landmarkPosition(city))
            scene = item
        }
        .onDisappear { scene?.removeAllChildren(); scene = nil }
        .allowsHitTesting(false)
    }
}

private struct WinterPostcard: View {
    let book: FlightBook
    let city: City
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var reverse = false
    @State private var spin = 0
    var body: some View {
        VStack(spacing: 13) {
            StoryHeader(title: book.name(city), backLabel: book.text("Travel album", "Альбом"), back: { dismiss() })
            ZStack {
                CityCard(city: city).opacity(reverse ? 0.24 : 1)
                if reverse, let record = book.record(city) {
                    route(record)
                } else if !reduced {
                    PostcardLights(city: city).id(spin)
                }
            }
            .aspectRatio(2 / 3, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10)).padding(11)
            .background(LinearGradient.paper, in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(LinearGradient.brass, lineWidth: 2))
            .overlay(alignment: .bottomTrailing) {
                if book.decoration == 3 { StoryArt("pine").frame(width: 67, height: 67) }
            }
            .overlay(alignment: .topTrailing) {
                if book.record(city)?.clean != nil { JourneySeal().scaleEffect(1.4).padding(18) }
            }
            .shadow(radius: 9, y: 5).padding(.horizontal, 22)
            HStack(spacing: 14) {
                if !reduced && !reverse {
                    Button { spin += 1 } label: { StoryCoin(symbol: "arrow.clockwise", size: 49) }
                        .buttonStyle(.plain).accessibilityLabel(book.text("Play the city scene again", "Повторить сцену города"))
                }
                if book.record(city)?.clean != nil {
                    Button(reverse ? book.text("Postcard", "Открытка") : book.text("Best route", "Лучший маршрут")) {
                        withAnimation(reduced ? nil : .easeInOut(duration: 0.28)) { reverse.toggle() }
                    }.buttonStyle(StoryButtonStyle()).frame(maxWidth: 244)
                }
            }.padding(.bottom, 19)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { StoryLandscape() }
        .statusBarHidden()
        .preferredColorScheme(.dark)
    }

    private func route(_ record: CityRecord) -> some View {
        Canvas { context, size in
            let scale = max(size.width / TownPainting.size.width, size.height / TownPainting.size.height)
            var line = Path()
            for (i, p) in record.line.enumerated() {
                let position = CGPoint(x: size.width / 2 + (Double(p[0]) - 500) * scale,
                                       y: size.height / 2 + (750 - Double(p[1])) * scale)
                if i == 0 { line.move(to: position) } else { line.addLine(to: position) }
            }
            context.stroke(line, with: .color(.winterCream), style: StrokeStyle(lineWidth: 4.6, lineCap: .round, lineJoin: .round))
            context.stroke(line, with: .color(.holly), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
        }
    }
}

private struct Keepsakes: View {
    @Bindable var book: FlightBook
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    private let icons = ["circle", "snowflake", "circle.circle", "tree.fill", "sparkles", "seal.fill", "star.fill"]
    var body: some View {
        let names = book.russian
            ? ["Без украшений", "Снежный след", "Медная оправа", "Еловая рамка", "След из огоньков", "Эмалевая крышка", "30 звёзд"]
            : ["Original", "Snow trail", "Copper rim", "Fir frame", "Trail of lights", "Enamel lid", "30 stars"]
        StoryPage(book.text("Keepsakes", "Сувениры"), backLabel: book.text("Travel album", "Альбом"), back: { dismiss() }) {
            VStack(spacing: 19) {
                HStack(spacing: 12) {
                    StoryArt("parcel").frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 7) {
                        Text(book.text("Postcards", "Открытки") + "    \(book.completed) / \(City.all.count)")
                            .font(.system(.headline, design: .rounded, weight: .bold))
                        JourneyMeter(completed: book.completed)
                    }
                }
                .foregroundStyle(Color.letterInk).padding(.horizontal, 19).padding(.vertical, 13)
                .background(Bookplate().fill(LinearGradient.paper))
                .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 1.6))
                let columns = [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 280 : 139), spacing: 14)]
                LazyVGrid(columns: columns, spacing: 15) {
                    ForEach(0..<7, id: \.self) { i in
                        let owned = book.completed >= i * 5
                        let selected = book.decoration == i
                        Button { book.decoration = i } label: {
                            VStack(spacing: 7) {
                                ZStack {
                                    StoryCoin(symbol: icons[i], size: 53, red: selected)
                                    if selected { JourneySeal().offset(x: 22, y: 20) }
                                }
                                Text(names[i]).font(.system(.subheadline, design: .rounded, weight: .bold))
                                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.76)
                                    .frame(minHeight: 36)
                                if !owned {
                                    Label("\(i * 5)", systemImage: "lock.fill")
                                        .font(.footnote.bold()).foregroundStyle(Color.snowBlue)
                                } else {
                                    Text(selected ? book.text("Selected", "Выбрано") : book.text("Use", "Выбрать"))
                                        .font(.footnote.bold()).foregroundStyle(Color.winterGold)
                                }
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 14).padding(.horizontal, 5)
                            .background(Bookplate().fill(LinearGradient.velvet))
                            .overlay(Bookplate().strokeBorder(selected ? Color.winterGold : Color.snowBlue.opacity(0.31),
                                                             lineWidth: selected ? 2 : 1))
                            .saturation(owned ? 1 : 0.40)
                        }
                        .disabled(!owned).buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }.frame(maxWidth: 795)
        }
    }
}
