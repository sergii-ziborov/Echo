import SwiftUI

/// A complete, silent reading of the story. Turning a page never starts a flight
/// or changes which postcards the player owns.
struct MinuteBook: View {
    let book: FlightBook
    let close: () -> Void
    let playMovie: () -> Void

    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var focusedChapter: Int?

    private struct Leaf {
        let title: String
        let story: String
        let picture: String?
        init(_ title: String, _ story: String, _ picture: String? = nil) {
            self.title = title
            self.story = story
            self.picture = picture
        }
    }

    private var leaves: [Leaf] {
        [
            Leaf(book.text("The last mailbag", "Последняя почта"), book.text(
                "Every winter Tilly the clockmaker made two mugs of cocoa. By the time Santa got home, his was always cold.\n\nAt 11:59 the jammed lift finally opened. Out tumbled the last mailbag.\n\n“Santa! One minute to midnight and thirty towns to go!”",
                "Каждую зиму эльф-часовщица Тилли готовила две кружки какао. Пока Санта развозил подарки, его какао остывало.\n\nВ 23:59 заевший лифт наконец открылся. Из него вывалился мешок писем.\n\n— Санта! До полуночи минута! А у нас ещё тридцать городов!"
            ), "TillyPortrait"),
            Leaf(book.text("A little loop", "Золотая петелька"), book.text(
                "“Tilly, hand me the end of that minute.”\n“What for?”\n“Let’s tie it in a little loop.”\n\nTilly drew a golden thread from under the second hand. She joined Santa’s pocket watch to the tiny watch on her hat.\n\n“Can you hear me?” she whispered.\n“All the way up here!”",
                "— Тилли, дай-ка мне кончик этой минуты.\n— Зачем?\n— Завяжем её в петельку.\n\nТилли вытянула из-под секундной стрелки золотую нить. Соединила карманные часы Санты с крошечными часами на своей шапке.\n\n— Слышишь? — шепнула она.\n— Даже над облаками!"
            ), "MinuteDial"),
            Leaf(book.text("A familiar face", "Знакомое лицо"), book.text(
                "Over Rovaniemi, a silver sleigh slipped out of the golden trail.\n\n“Santa, someone’s following you!”\n“It’s me, Tilly. A few seconds ago.”\n\nSanta waved. A moment later the other Santa waved back.\n\n“Don’t meet nose to nose! You’ll both say ‘After you’ till spring!”",
                "Над Рованиеми из золотого следа вынырнули серебряные сани.\n\n— Санта, за тобой кто-то летит!\n— Это я, Тилли. Пару секунд назад.\n\nСанта помахал. Через пару секунд второй Санта помахал в ответ.\n\n— Только не встретьтесь нос к носу! Будете друг друга пропускать до весны!"
            ), "EchoSleigh"),
            Leaf(book.text("A knot of light", "Узелок на память"), book.text(
                "If the sleighs bumped, Tilly could pull the thread back three seconds and give Santa another try.\n\nAs the last window lit up, the thread tied itself in a knot. That town’s presents were safe! Santa turned the hands back and flew on.\n\nOne stitch of light for every town.",
                "Если сани сталкивались, Тилли тянула нитку на три секунды назад. Санта мог свернуть в другую сторону.\n\nКак только загоралось последнее окно, нитка затягивалась в узелок. Подарки оставались на месте! Санта переводил стрелки назад и летел дальше.\n\nОдин город — один золотой стежок."
            )),
            Leaf(book.text("Still hot", "Пока горячее"), book.text(
                "The lanterns of Santa Fe glowed. All thirty stitches shone on the watch lid. Tilly let go of the thread.\n\nA floorboard creaked. There was Santa, with steam curling up from both mugs.\n\n“Why aren’t you drinking yours?”\n“I’ve never seen you blow on your cocoa before.”\n\nThat year, Santa washed the mugs.",
                "В Санта-Фе зажглись фонарики. На часах вспыхнул тридцатый стежок. Тилли отпустила нитку.\n\nСкрипнула половица. Санта дома! Над обеими кружками вился пар.\n\n— Ты чего не пьёшь?\n— Никогда ещё не видела, как ты дуешь на какао.\n\nВ тот год кружки мыл Санта."
            ))
        ]
    }

    var body: some View {
        let chapters = leaves
        VStack(spacing: 2) {
            StoryHeader(title: book.text("One More Minute", "Ещё одна минута"),
                        backLabel: book.text("Back", "Назад"), back: close,
                        trailingIcon: page == 0 ? nil : "play.fill",
                        trailingLabel: book.text("Watch the film", "Смотреть мультфильм"),
                        trailingAction: playMovie, singleLine: !typeSize.isAccessibilitySize)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            GeometryReader { geo in
                if reduced || voiceOver {
                    chapter(chapters[page], index: page, size: geo.size).id(page)
                } else {
                    TabView(selection: $page) {
                        ForEach(chapters.indices, id: \.self) { index in
                            chapter(chapters[index], index: index, size: geo.size).tag(index)
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            controls(count: chapters.count)
        }
        .frame(maxWidth: 1024)
        .frame(maxWidth: .infinity)
        .background { StoryLandscape() }
        .statusBarHidden()
        #if DEBUG
        .onAppear { if let leaf = ShellPreview.number(after: "-minutePage") { page = min(leaf - 1, chapters.count - 1) } }
        #endif
        .accessibilityAction(.escape, close)
        .onChange(of: page) {
            if voiceOver { focusedChapter = page }
        }
    }

    private func chapter(_ leaf: Leaf, index: Int, size: CGSize) -> some View {
        let spread = size.width >= 730 && !typeSize.isAccessibilitySize
        let arrangement = spread ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(spacing: 13))
        let tall = min(540, size.height * 0.85)
        let compact = max(138, min(370, size.height * (index == 0 ? 0.35 : index == 4 ? 0.30 : 0.35)))
        return ScrollView {
            arrangement {
                picture(leaf, index: index)
                    .frame(height: spread ? tall : compact)
                    .frame(maxWidth: spread ? min(size.width * 0.4, tall * 0.79) : .infinity)
                    .padding(.bottom, index == 0 ? 25 : 0)
                    .overlay(alignment: .bottom) {
                        if index == 0 {
                            Button(action: playMovie) {
                                Label(book.text("Watch the film", "Смотреть мультфильм"), systemImage: "play.fill")
                            }
                            .buttonStyle(StoryButtonStyle())
                            .frame(maxWidth: 310)
                            .padding(.horizontal, 10)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        }
                    }

                StoryPanel(paper: true, frost: false) {
                    VStack(spacing: 10) {
                        Text(leaf.title)
                            .font(.system(.title2, design: .serif, weight: .heavy))
                            .foregroundStyle(Color.holly)
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityFocused($focusedChapter, equals: index)
                        Text(leaf.story)
                            .font(.system(spread ? .title3 : .body, design: .serif))
                            .lineSpacing(spread ? 4 : 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.horizontal, 17).padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: size.height)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func picture(_ leaf: Leaf, index: Int) -> some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient.velvet
                if let name = leaf.picture {
                    // All three portraits come from the same vertical film.
                    // Frame the eyes on the first page and the hands on the next.
                    let frameWidth = max(w, h * 9 / 16)
                    let bias = index == 0 ? 0.105 : 0.024
                    StoryArt(name)
                        .frame(width: frameWidth, height: frameWidth * 16 / 9)
                        .offset(y: max(0, frameWidth * 16 / 9 - h) * bias)
                } else if index == 3 {
                    WinterStarlight()
                    StoryArt("village").frame(width: w).position(x: w / 2, y: h + w * 0.12)
                    StitchWatch().frame(width: h * 0.91, height: h * 0.91)
                } else {
                    CocoaForTwo(visible: page == index)
                }
            }
            .frame(width: w, height: h)
            .clipShape(Bookplate())
            .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 2))
            .overlay(Bookplate().inset(by: 5).stroke(Color.winterCream.opacity(0.46), lineWidth: 1))
            .shadow(color: .black.opacity(0.46), radius: 6, y: 4)
            .accessibilityHidden(true)
        }
    }

    private func controls(count: Int) -> some View {
        let last = page == count - 1
        return HStack(spacing: 12) {
            Button { turn(-1) } label: { StoryCoin(symbol: "chevron.left", size: 48) }
                .disabled(page == 0).opacity(page == 0 ? 0.35 : 1)
                .accessibilityLabel(book.text("Previous page", "Предыдущая страница"))
            HStack(spacing: 10) {
                ForEach(0..<count, id: \.self) { mark in
                    if mark == page {
                        StoryStar(size: 21)
                    } else {
                        Circle().fill(mark < page ? Color.winterGold : Color.snowBlue.opacity(0.6))
                            .frame(width: 6, height: 6)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(book.text("Page \(page + 1) of \(count)", "Страница \(page + 1) из \(count)"))
            Button {
                if last { close() } else { turn(1) }
            } label: {
                StoryCoin(symbol: last ? "checkmark" : "chevron.right", size: 48, red: true)
            }
            .accessibilityLabel(last ? book.text("Back", "Назад") : book.text("Next page", "Следующая страница"))
        }
        .buttonStyle(.plain)
        .frame(maxWidth: 444)
        .padding(.horizontal, 22).padding(.top, 5).padding(.bottom, 10)
    }

    private func turn(_ amount: Int) {
        withAnimation(reduced || voiceOver ? nil : .easeInOut(duration: 0.32)) {
            page = min(leaves.count - 1, max(0, page + amount))
        }
    }
}

private struct StitchWatch: View {
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.height, geo.size.width)
            ZStack {
                StoryArt("timeLid").shadow(color: .black.opacity(0.53), radius: 7, y: 6)
                ForEach(0..<30, id: \.self) { i in
                    Capsule().fill(Color.winterCream)
                        .frame(width: size * 0.039, height: size * 0.012)
                        .shadow(color: .orange, radius: 4)
                        .offset(y: -size * 0.396)
                        .rotationEffect(.degrees(Double(i) * 12))
                }
            }.frame(width: size, height: size)
        }
    }
}

private struct CocoaForTwo: View {
    let visible: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let unit = min(w * 0.38, h * 0.66)
            ZStack {
                LinearGradient(colors: [.polarNight, .storyBlue, .spruce], startPoint: .top, endPoint: .bottom)
                WinterStarlight()
                StoryArt("village").frame(width: w * 1.05).position(x: w * 0.5, y: h * 0.65 + w * 0.17)
                Rectangle().fill(LinearGradient(colors: [.oldGold, .brown, .letterInk], startPoint: .top, endPoint: .bottom))
                    .frame(height: h * 0.26).position(x: w * 0.5, y: h * 0.87)
                ForEach(0..<2, id: \.self) { i in
                    let big = i == 1
                    let size = big ? unit : unit * 0.81
                    mug(size, big: big)
                        .position(x: w * 0.5 + unit * (big ? 0.46 : -0.42),
                                  y: h * (big ? 0.84 : 0.87) - size * 0.34)
                }
            }.frame(width: w, height: h)
        }
    }

    private func mug(_ size: CGFloat, big: Bool) -> some View {
        let enamel = big ? Color.winterRed : Color.spruce
        return ZStack {
            Ellipse().fill(Color.black.opacity(0.33))
                .frame(width: size, height: size * 0.15).blur(radius: 3).offset(y: size * 0.33)
            Ellipse().stroke(enamel, lineWidth: size * 0.085)
                .frame(width: size * 0.37, height: size * 0.39)
                .offset(x: size * (big ? 0.42 : -0.42))
            RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                .fill(LinearGradient(colors: [.letterInk, enamel, enamel, .letterInk], startPoint: .leading, endPoint: .trailing))
                .frame(width: size * 0.83, height: size * 0.63)
                .overlay(Image(systemName: big ? "snowflake" : "star.fill")
                    .font(.system(size: size * 0.25, weight: .medium)).foregroundStyle(Color.winterCream)
                    .offset(y: size * 0.045))
            ZStack {
                Ellipse().fill(Color.winterCream)
                Ellipse().fill(Color(red: 0.23, green: 0.076, blue: 0.031)).padding(size * 0.035)
                ForEach(0..<(big ? 3 : 1), id: \.self) { j in
                    RoundedRectangle(cornerRadius: size * 0.027).fill(LinearGradient.paper)
                        .frame(width: size * 0.125, height: size * 0.085)
                        .rotationEffect(.degrees(Double(j) * 24 - 22))
                        .offset(x: big ? CGFloat(j - 1) * size * 0.161 : 0, y: j == 1 ? -size * 0.033 : 0)
                }
            }
            .frame(width: size * 0.83, height: size * 0.20).offset(y: -size * 0.27)
            TimelineView(.animation(minimumInterval: 1.0 / 18, paused: reduced || !visible || phase != .active)) { clock in
                let t = reduced ? 0 : clock.date.timeIntervalSinceReferenceDate * 2.2
                Canvas { context, bounds in
                    let middle = bounds.width * 0.5
                    for i in -1...1 {
                        var steam = Path()
                        let x = middle + CGFloat(i) * size * 0.155
                        for j in 0...20 {
                            let p = CGFloat(j) / 20
                            let drift = sin(p * 6.3 + t + Double(i)) * p * size * 0.094
                            let pt = CGPoint(x: x + drift, y: bounds.height * (1 - p))
                            if j == 0 { steam.move(to: pt) } else { steam.addLine(to: pt) }
                        }
                        context.stroke(steam, with: .linearGradient(Gradient(colors: [.clear, .winterCream.opacity(0.66), .clear]),
                            startPoint: .zero, endPoint: CGPoint(x: 0, y: bounds.height)), lineWidth: size * 0.024)
                    }
                }.blur(radius: 1.3)
            }
            .frame(width: size, height: size * 0.52).offset(y: -size * 0.55)
        }.frame(width: size, height: size * 0.68)
    }
}
