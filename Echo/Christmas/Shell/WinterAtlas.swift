import SwiftUI

struct WinterAtlas: View {
    let book: FlightBook
    let back: () -> Void
    let play: (City) -> Void
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var page: Int
    @State private var selection: Int
    @State private var postcard: City?
    @State private var showRewards = false

    init(book: FlightBook, start: Int, back: @escaping () -> Void, play: @escaping (City) -> Void) {
        self.book = book
        self.back = back
        self.play = play
        _page = State(initialValue: (start - 1) / 5)
        _selection = State(initialValue: start - 1)
    }

    private var city: City { City.all[selection] }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 700
            VStack(spacing: 12) {
                HStack {
                    Button(action: back) { Image(systemName: "chevron.left").frame(width: 44, height: 44) }
                        .accessibilityLabel(book.text("Home", "Главная"))
                    Spacer()
                    Text(book.text("Travel album", "Альбом"))
                        .font(.system(.title2, design: .serif, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                    Spacer()
                    Button { showRewards = true } label: {
                        Image(systemName: "seal.fill").frame(width: 44, height: 44)
                    }.accessibilityLabel(book.text("Keepsakes", "Сувениры"))
                }.font(.title3.bold()).padding(.horizontal, 12).foregroundStyle(Color.winterCream)

                if voiceOver || dynamicType.isAccessibilitySize {
                    List(City.all.filter { book.isOpen($0) }) { city in
                        Button { selection = city.number - 1 } label: {
                            Label(book.name(city), systemImage: city.number <= book.completed ? "checkmark.seal" : "pin")
                        }
                        .accessibilityAddTraits(selection == city.number - 1 ? .isSelected : [])
                    }.scrollContentBackground(.hidden).tint(.winterCream)
                    actions
                } else if wide {
                    HStack(spacing: 20) {
                        pages.frame(maxWidth: .infinity)
                        VStack(spacing: 16) {
                            albumCard
                            actions
                        }.frame(maxWidth: .infinity)
                    }.padding(.horizontal, 18)
                } else {
                    pages
                    actions
                }
            }
            .frame(width: geo.size.width, height: geo.size.height).padding(.bottom, 8)
        }
        .background(LinearGradient(colors: [.winterInk, Color(red: 0.031, green: 0.206, blue: 0.240)],
                                   startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .sheet(item: $postcard) { WinterPostcard(book: book, city: $0) }
        .sheet(isPresented: $showRewards) { Keepsakes(book: book) }
    }

    private var albumCard: some View {
        CityCard(city: city)
            .aspectRatio(2 / 3, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay { if !book.isOpen(city) { Color.winterInk.opacity(0.62); Image(systemName: "lock.fill") } }
            .padding(9).background(Color.winterCream, in: RoundedRectangle(cornerRadius: 12))
            .rotationEffect(.degrees(1.5)).shadow(radius: 7, y: 5)
    }

    private var pages: some View {
        VStack(spacing: 5) {
            TabView(selection: $page) {
                ForEach(0..<6, id: \.self) { p in
                    AtlasPaper(book: book, index: p, selection: $selection)
                        .padding(.horizontal, 16).padding(.vertical, 6).tag(p)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: page) {
                if selection / 5 != page { selection = min(page * 5 + 4, max(page * 5, book.completed)) }
            }
            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { index in
                    Capsule().fill(index == page ? Color.winterGold : .white.opacity(0.3))
                        .frame(width: index == page ? 21 : 7, height: 7)
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 9) {
            HStack(spacing: 9) {
                if book.record(city)?.clean != nil { Image(systemName: "checkmark.seal.fill").foregroundStyle(Color.winterGold) }
                Text(book.name(city)).font(.system(.title, design: .serif, weight: .bold))
                    .lineLimit(1).minimumScaleFactor(0.55)
            }
            if book.isOpen(city) {
                HStack(spacing: 12) {
                    if city.number <= book.completed {
                        Button { postcard = city } label: {
                            Image(systemName: "photo.on.rectangle.angled").font(.title3.bold())
                                .frame(width: 55, height: 55)
                                .background(.white.opacity(0.1), in: Circle())
                        }.accessibilityLabel(book.text("View postcard", "Посмотреть открытку"))
                    }
                    Button { play(city) } label: {
                        Text(city.number <= book.completed ? book.text("Replay", "Повторить") : book.text("Play", "Играть"))
                    }.buttonStyle(WinterButton()).frame(maxWidth: 240)
                }
            } else {
                Label(book.text("Locked", "Закрыто"), systemImage: "lock.fill").font(.headline)
                    .frame(height: 58).foregroundStyle(Color.winterGold)
            }
        }.frame(maxWidth: .infinity).padding(.horizontal, 18).padding(.bottom, 14)
            .foregroundStyle(Color.winterCream)
    }
}

private struct AtlasPaper: View {
    let book: FlightBook
    let index: Int
    @Binding var selection: Int
    private let route: [CGPoint] = [
        CGPoint(x: 0.24, y: 0.22), CGPoint(x: 0.73, y: 0.19),
        CGPoint(x: 0.50, y: 0.50), CGPoint(x: 0.235, y: 0.79), CGPoint(x: 0.76, y: 0.78)
    ]

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let side = min(size.width * 0.31, size.height * 0.233)
            let points = route.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
            ZStack {
                RoundedRectangle(cornerRadius: 21).fill(
                    LinearGradient(colors: [Color(red: 0.99, green: 0.942, blue: 0.783),
                                            Color(red: 0.91, green: 0.805, blue: 0.61)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: 16).inset(by: 8)
                    .stroke(Color(red: 0.56, green: 0.37, blue: 0.16).opacity(0.45), lineWidth: 1)
                Canvas { context, size in
                    let grid = Color.brown.opacity(0.10)
                    for i in 1..<14 {
                        var rule = Path()
                        let x = size.width * Double(i) / 14, y = size.height * Double(i) / 14
                        rule.move(to: CGPoint(x: x, y: 12))
                        rule.addLine(to: CGPoint(x: x, y: size.height - 12))
                        rule.move(to: CGPoint(x: 12, y: y))
                        rule.addLine(to: CGPoint(x: size.width - 12, y: y))
                        context.stroke(rule, with: .color(grid), lineWidth: 0.5)
                    }
                    var line = Path()
                    line.move(to: points[0])
                    for i in 1..<5 {
                        let a = points[i - 1], b = points[i]
                        let dy = size.height * (i.isMultiple(of: 2) ? -0.11 : 0.09)
                        let cx = (a.x + b.x) * 0.5 + (i == 2 ? -size.width * 0.22 : 0)
                        line.addQuadCurve(to: b, control: CGPoint(x: cx, y: (a.y + b.y) / 2 + dy))
                    }
                    context.stroke(line, with: .color(Color.winterRed.opacity(0.62)),
                                   style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 6]))
                }
                Image(systemName: "location.north.circle")
                    .font(.system(size: 40, weight: .light)).foregroundStyle(.brown.opacity(0.47))
                    .rotationEffect(.degrees(30)).position(x: size.width * 0.83, y: size.height * 0.48)
                ForEach(0..<5, id: \.self) { i in
                    let item = City.all[index * 5 + i]
                    Button { selection = item.number - 1 } label: {
                        stamp(item, side: side)
                    }.buttonStyle(.plain)
                        .position(points[i]).accessibilityLabel(book.name(item))
                }
                Text(String(format: "%02d  /  06", index + 1)).font(.caption2.monospaced().bold())
                    .foregroundStyle(.brown).frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 14)
            }.shadow(color: .black.opacity(0.28), radius: 7, y: 3)
        }
    }

    private func stamp(_ city: City, side: CGFloat) -> some View {
        let selected = selection + 1 == city.number
        let open = book.isOpen(city)
        let done = book.record(city) != nil
        return ZStack {
            Circle().fill(done ? Color.winterInk : Color.winterCream.opacity(0.74))
            if open {
                CityCard(city: city).aspectRatio(2 / 3, contentMode: .fill)
                    .frame(width: side, height: side).clipped().clipShape(Circle())
                if !done {
                    Circle().fill(.orange.opacity(0.23))
                    Image(systemName: "flame.fill").foregroundStyle(Color.winterGold)
                        .shadow(color: .orange, radius: 5).font(.title3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            } else {
                if let landmark = UIImage(named: String(format: "city%02da", city.number)) {
                    Image(uiImage: landmark).renderingMode(.template).resizable().scaledToFit()
                        .padding(side * 0.13).foregroundStyle(.brown.opacity(0.21))
                }
                Image(systemName: "lock.fill").font(.system(size: side * 0.18)).foregroundStyle(.brown.opacity(0.82))
                    .padding(4).background(Color.winterCream.opacity(0.82), in: Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
            Circle().strokeBorder(open ? Color.winterGold : .brown.opacity(0.45),
                                  style: StrokeStyle(lineWidth: open ? 3 : 1, dash: open ? [] : [4, 3]))
            if selected { Circle().stroke(Color.winterRed, lineWidth: 3).padding(-4) }
            if book.record(city)?.clean != nil {
                Image(systemName: "checkmark.seal.fill").symbolRenderingMode(.palette)
                    .foregroundStyle(.brown, Color.winterGold).font(.title3)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
            Text(String(format: "%02d", city.number)).font(.caption.bold().monospacedDigit())
                .foregroundStyle(open ? Color.winterCream : .brown)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(open ? Color.winterRed : Color.winterCream, in: Capsule())
                .offset(y: side * 0.46)
        }.frame(width: side, height: side).shadow(color: .brown.opacity(0.23), radius: 2, y: 2)
    }
}

private struct WinterPostcard: View {
    let book: FlightBook
    let city: City
    @Environment(\.dismiss) private var dismiss
    @State private var reverse = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ZStack {
                    CityCard(city: city).opacity(reverse ? 0.23 : 1)
                    if reverse, let record = book.record(city) {
                        Canvas { context, size in
                            var line = Path()
                            for (i, p) in record.line.enumerated() {
                                let position = CGPoint(x: Double(p[0]) * size.width / 1000,
                                                       y: (1500 - Double(p[1])) * size.height / 1500)
                                if i == 0 { line.move(to: position) } else { line.addLine(to: position) }
                            }
                            context.stroke(line, with: .color(.winterRed), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        }
                    }
                }
                .aspectRatio(2 / 3, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(12).background(Color.winterCream, in: RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .bottomTrailing) {
                    if book.decoration == 3 { Image(uiImage: UIImage(named: "pine") ?? UIImage()).resizable().frame(width: 67, height: 67) }
                }
                .shadow(radius: 9, y: 5)
                if book.record(city)?.clean != nil {
                    Button(reverse ? book.text("Postcard", "Открытка") : book.text("Best route", "Лучший маршрут")) {
                        reverse.toggle()
                    }.buttonStyle(.borderedProminent).tint(.winterRed)
                }
            }.padding(22).frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.winterInk.ignoresSafeArea())
                .navigationTitle(book.name(city)).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button(book.text("Done", "Готово")) { dismiss() } }
        }
    }
}

private struct Keepsakes: View {
    @Bindable var book: FlightBook
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let names = book.russian
            ? ["Без украшений", "Снежный след", "Медная оправа", "Еловая рамка", "След из огоньков", "Эмалевая крышка", "30 звёзд"]
            : ["Original", "Snow trail", "Copper rim", "Fir frame", "Trail of lights", "Enamel lid", "30 stars"]
        let icons = ["circle", "snowflake", "circle.circle", "tree.fill", "sparkles", "seal.fill", "star.fill"]
        NavigationStack {
            List(0..<7, id: \.self) { i in
                let owned = book.completed >= i * 5
                Button { book.decoration = i } label: {
                    HStack {
                        Label(names[i], systemImage: icons[i])
                        Spacer()
                        if !owned { Label("\(i * 5)", systemImage: "lock.fill") }
                        else if book.decoration == i { Image(systemName: "checkmark.circle.fill") }
                    }.frame(minHeight: 42)
                }.disabled(!owned)
            }
            .scrollContentBackground(.hidden).background(Color.winterInk).tint(.winterGold)
            .navigationTitle(book.text("Keepsakes", "Сувениры")).navigationBarTitleDisplayMode(.inline)
            .toolbar { Button(book.text("Done", "Готово")) { dismiss() } }
        }
    }
}
