import SwiftUI

struct WinterRecords: View {
    let book: FlightBook
    let album: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    private var locale: Locale { Locale(identifier: book.russian ? "ru_RU" : "en_US") }
    @State private var calm = false
    private let center = WinterCenter.shared

    var body: some View {
        StoryPage(book.text("Records", "Рекорды"), backLabel: book.text("Back", "Назад"), back: { dismiss() }) {
            StoryColumns {
                VStack(spacing: 16) {
                    trophyCase
                    Button(action: album) {
                        HStack(spacing: 13) {
                            postcardStack
                            VStack(alignment: .leading, spacing: 7) {
                                HStack {
                                    Text(book.text("Postcards", "Открытки"))
                                        .font(.system(.headline, design: .rounded, weight: .bold))
                                    Spacer(minLength: 3)
                                    Text("\(book.completed) / \(City.all.count)")
                                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                                }
                                .lineLimit(1).minimumScaleFactor(0.7)
                                JourneyMeter(completed: book.completed)
                            }
                            Image(systemName: "chevron.right").font(.footnote.bold())
                        }
                        .foregroundStyle(Color.letterInk).padding(.vertical, 10).padding(.horizontal, 15)
                        .background(Bookplate().fill(LinearGradient.paper))
                        .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 1.6))
                        .shadow(color: .black.opacity(0.29), radius: 4, y: 3)
                    }.buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                    MedalCase(book: book)
                    leaderboards
                }
            } right: {
                VStack(spacing: 14) {
                    StoryHeading(title: book.text("Shortest routes", "Кратчайшие маршруты"))
                    StoryChoice(options: [book.text("Journey", "Путешествие"), book.text("Unhurried", "Без спешки")],
                                selected: calm ? 1 : 0) { calm = $0 == 1 }
                    routes
                }
            }
        }
        .onAppear { center.sync(book) }
        .onDisappear { center.leaveRecords() }
    }

    private var leaderboards: some View {
        StoryPanel(frost: false) {
            VStack(spacing: 12) {
                Toggle(isOn: Binding(get: { center.enabled }, set: { center.setEnabled($0, book: book) })) {
                    Label("Game Center", systemImage: "gamecontroller.fill")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                }
                .tint(Color.spruce)
                .accessibilityIdentifier("records.gameCenter")
                switch center.connection {
                case .off:
                    note("Turn on Game Center to share your best scores from future flights.",
                         "Включите Game Center, чтобы делиться лучшими результатами новых полётов.")
                case .connecting:
                    ProgressView(book.text("Connecting…", "Подключаемся…")).tint(Color.winterGold)
                case .signIn, .unavailable:
                    if center.connection == .unavailable {
                        note("Records are safe on this device. Check your connection and sign in to Game Center in Settings.",
                             "Рекорды сохранены. Проверьте сеть и вход в Game Center в настройках устройства.")
                    }
                    Button(book.text("Sign in", "Войти")) { center.signIn(book) }
                        .buttonStyle(StoryButtonStyle(secondary: true))
                case .connected:
                    Button { center.open(.journey, book: book) } label: {
                        Label(book.text("Journey", "Путешествие"), systemImage: "trophy.fill")
                    }.buttonStyle(StoryButtonStyle(secondary: true))
                    Button { center.open(.endless, book: book) } label: {
                        Label(book.text("Endless Night", "Бесконечная ночь"), systemImage: "infinity")
                    }.buttonStyle(StoryButtonStyle(secondary: true))
                    if !center.waiting.isEmpty {
                        note("Your score is saved. We’ll retry when you play or reopen Records.",
                             "Рекорд сохранён. Повторим отправку после полёта или при открытии рекордов.")
                    } else {
                        note("Only flights started while signed in count. Unhurried and standalone Watch scores stay local.",
                             "В зачёт идут полёты после входа. Результаты «Без спешки» и игры на часах остаются на устройстве.")
                    }
                }
            }
        }
    }

    private func note(_ en: String, _ ru: String) -> some View {
        Text(book.text(en, ru)).font(.footnote).foregroundStyle(Color.snowBlue)
            .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
    }

    private var trophyCase: some View {
        StoryPanel(frost: false) {
            VStack(spacing: 10) {
                HStack(spacing: 13) {
                    GoldenCup().frame(width: 94, height: 99)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(book.text("Journey score", "Очки путешествия"))
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundStyle(Color.snowBlue)
                        Text(book.score.formatted(.number.locale(locale)))
                            .font(.system(size: 39, weight: .heavy, design: .serif))
                            .foregroundStyle(LinearGradient(colors: [.winterCream, .winterGold], startPoint: .top, endPoint: .bottom))
                            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.53)
                            .shadow(color: Color.polarNight, radius: 2, y: 2)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.accessibilityElement(children: .combine)
                Rectangle().fill(LinearGradient(colors: [.clear, .winterGold.opacity(0.55), .clear],
                                                startPoint: .leading, endPoint: .trailing)).frame(height: 1)
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    metric("infinity", book.text("Endless Night", "Бесконечная ночь"), book.endlessBest)
                    if !typeSize.isAccessibilitySize {
                        Rectangle().fill(Color.winterGold.opacity(0.27)).frame(width: 1, height: 34)
                    }
                    metric("applewatch", "Apple Watch", book.watchBest)
                }
            }
        }
    }

    private func metric(_ symbol: String, _ name: String, _ value: Int) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.headline).foregroundStyle(Color.winterGold)
                Text(value.formatted(.number.locale(locale)))
                    .font(.system(.title3, design: .rounded, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.6)
            }
            Text(name).font(.system(.caption, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.snowBlue).lineLimit(2).minimumScaleFactor(0.79)
        }.frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }

    private var postcardStack: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4).fill(Color.winterCream)
                .frame(width: 52, height: 35).rotationEffect(.degrees(-14)).offset(x: -3, y: -1)
            ZStack {
                Color.storyBlue
                StoryArt("village").frame(width: 61, height: 61).offset(y: 3)
                StoryStar(size: 7).offset(x: 11, y: -8)
            }
            .frame(width: 52, height: 35).clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white, lineWidth: 2))
            .rotationEffect(.degrees(5))
        }.frame(width: 58, height: 48).shadow(color: .brown.opacity(0.36), radius: 2, y: 2)
            .accessibilityHidden(true)
    }

    private var routes: some View {
        VStack(spacing: 9) {
            if book.completed == 0 {
                StoryPanel(frost: false) {
                    VStack(spacing: 5) {
                        StoryArt("lit1").frame(width: 101, height: 86)
                        Text(book.text("Light up the first city to collect your first postcard.",
                                       "Зажгите огни первого города, чтобы получить открытку."))
                            .multilineTextAlignment(.center).font(.callout)
                    }
                }
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(City.all.prefix(book.completed)) { city in
                        row(city, record: book.record(city))
                    }
                }
                if !calm {
                    HStack(spacing: 8) {
                        JourneySeal()
                        Text(book.text("A gold seal marks a flight without rewinding.",
                                       "Золотая печать отмечает полёт без отмотки."))
                            .font(.footnote).foregroundStyle(Color.snowBlue).fixedSize(horizontal: false, vertical: true)
                    }.padding(.vertical, 3)
                }
            }
        }
    }

    private func row(_ city: City, record: CityRecord?) -> some View {
        let value = calm ? record?.relaxed : record?.normal
        return HStack(spacing: 11) {
            StoryArt(String(format: "city%02da", city.number))
                .frame(width: 49, height: 48)
                .background(Circle().fill(Color.snowBlue.opacity(0.15)))
                .shadow(color: .black.opacity(0.22), radius: 2, y: 2)
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 7))
            layout {
                Text(book.name(city)).font(.system(.body, design: .serif, weight: .bold))
                    .lineLimit(2).minimumScaleFactor(0.75)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                HStack(spacing: 5) {
                    if !calm && record?.clean != nil {
                        JourneySeal().accessibilityLabel(book.text("No rewind", "Без отмотки"))
                    }
                    if let value {
                        Text(value.formatted(.number.precision(.fractionLength(1)).locale(locale)))
                            .font(.system(.body, design: .rounded, weight: .bold)).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.65)
                    } else { Text("—") }
                }.foregroundStyle(Color.winterGold)
            }
        }
        .padding(.leading, 10).padding(.trailing, 15).padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Color.storyBlue.opacity(0.96), .polarNight.opacity(0.80)],
                                   startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(Color.snowBlue.opacity(0.19), lineWidth: 0.8))
        .accessibilityElement(children: .combine)
    }
}

private struct MedalCase: View {
    let book: FlightBook
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let earned = book.medals
        let medals = FlightMedal.allCases
        let title = book.text("Medals", "Медали")
        StoryPanel(frost: false) {
            VStack(spacing: 0) {
                Button {
                    withAnimation(reduced ? nil : .easeInOut(duration: 0.22)) { expanded.toggle() }
                } label: {
                    VStack(spacing: 9) {
                        HStack(spacing: 9) {
                            Text(title).font(.system(.title3, design: .serif, weight: .bold))
                            Spacer(minLength: 0)
                            Text("\(earned.count) / \(medals.count)").monospacedDigit()
                                .foregroundStyle(Color.winterGold)
                            Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        }
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        if !expanded {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 8) {
                                ForEach(medals) { medal in
                                    FlightMedallion(medal: medal, earned: earned.contains(medal), size: 38)
                                }
                            }
                        }
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("records.medals")
                .accessibilityLabel(title)
                .accessibilityValue(book.text("\(earned.count) of \(medals.count) earned",
                                              "Получено \(earned.count) из \(medals.count)"))
                .accessibilityHint(expanded ? book.text("Hide the list", "Скрыть список")
                                            : book.text("Show how to earn each medal", "Как получить каждую медаль"))
                if expanded {
                    ForEach(medals) { medal in
                        Divider().overlay(Color.winterGold.opacity(0.32)).padding(.vertical, 12)
                        detail(medal, earned: earned.contains(medal))
                    }
                }
            }
        }
    }

    private func detail(_ medal: FlightMedal, earned: Bool) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 13))
        let title = medal.title(russian: book.russian)
        let condition = medal.requirement(russian: book.russian)
        let status = earned ? book.text("Earned", "Получена") : book.text("Locked", "Не получена")
        return layout {
            FlightMedallion(medal: medal, earned: earned, size: 46)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(earned ? Color.winterGold : .winterCream)
                Text(condition).font(.system(.subheadline, design: .rounded)).foregroundStyle(Color.snowBlue)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). \(status). \(condition)")
    }
}

/// Shared by the in-flight award and the collection. The enclosing view
/// supplies the localized name, progress or VoiceOver announcement.
struct FlightMedallion: View {
    let medal: FlightMedal
    let earned: Bool
    let size: CGFloat

    var body: some View {
        let silver = LinearGradient(colors: [.snowBlue.opacity(0.62), .storyBlue, .snowBlue.opacity(0.37)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing)
        let enamel = LinearGradient(colors: [.winterRed, .holly, Color(red: 0.34, green: 0.04, blue: 0.08)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing)
        return ZStack {
            Circle().fill(Color.polarNight).offset(y: size * 0.045)
            Circle().fill(earned ? LinearGradient.brass : silver)
            Circle().inset(by: size * 0.065).fill(earned ? enamel : LinearGradient.velvet)
            Circle().inset(by: size * 0.115)
                .stroke((earned ? Color.winterGold : .snowBlue).opacity(earned ? 0.62 : 0.18),
                        lineWidth: size * 0.024)
            Image(systemName: medal.symbol).resizable().scaledToFit().fontWeight(.bold)
                .frame(width: size * 0.52, height: size * 0.46)
                .foregroundStyle(earned ? Color.winterCream : .snowBlue.opacity(0.54))
                .shadow(color: .black.opacity(0.45), radius: 0.8, y: 1)
            if earned {
                StoryStar(size: size * 0.32).offset(x: -size * 0.31, y: -size * 0.31)
            } else {
                Image(systemName: "lock.fill").font(.system(size: size * 0.20, weight: .bold))
                    .frame(width: size * 0.37, height: size * 0.37)
                    .foregroundStyle(Color.snowBlue).background(Color.polarNight, in: Circle())
                    .overlay(Circle().strokeBorder(Color.snowBlue.opacity(0.52), lineWidth: 0.8))
                    .offset(x: size * 0.32, y: size * 0.32)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: earned ? Color.winterGold.opacity(0.39) : .clear, radius: size * 0.13)
        .accessibilityHidden(true)
    }
}

struct JourneySeal: View {
    var body: some View {
        ZStack {
            Image(systemName: "seal.fill").font(.system(size: 20)).foregroundStyle(LinearGradient.brass)
            Image(systemName: "checkmark").font(.system(size: 9, weight: .black)).foregroundStyle(Color.letterInk)
        }.frame(width: 22, height: 22).shadow(color: .black.opacity(0.23), radius: 1, y: 1)
    }
}

struct JourneyMeter: View {
    let completed: Int
    var body: some View {
        GeometryReader { g in
            let portion = CGFloat(completed) / CGFloat(City.all.count)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.letterInk.opacity(0.19))
                if completed > 0 {
                    Capsule().fill(LinearGradient(colors: [.spruce, Color(red: 0.112, green: 0.55, blue: 0.444)],
                                                  startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(7, g.size.width * portion))
                }
                ForEach(1..<6, id: \.self) { i in
                    Circle().fill(Color.winterCream).frame(width: 3, height: 3)
                        .position(x: g.size.width * CGFloat(i) / 6, y: g.size.height * 0.5)
                }
            }
        }.frame(height: 8).accessibilityHidden(true)
    }
}

/// A fluted gold cup with a ruby enamel star, ribbon and separate metal handles.
private struct GoldenCup: View {
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.winterGold.opacity(0.40), .clear],
                                         center: .center, startRadius: 6, endRadius: 49))
            ForEach(0..<12, id: \.self) { i in
                Capsule().fill(Color.winterGold.opacity(0.36)).frame(width: 1.4, height: 8)
                    .offset(y: -41).rotationEffect(.degrees(Double(i) * 30))
            }
            Canvas { c, _ in
                for side in [false, true] {
                    var handle = c
                    if side { handle.translateBy(x: 94, y: 0); handle.scaleBy(x: -1, y: 1) }
                    var loop = Path()
                    loop.move(to: CGPoint(x: 25, y: 25))
                    loop.addCurve(to: CGPoint(x: 40, y: 58), control1: CGPoint(x: 1, y: 12), control2: CGPoint(x: 7, y: 52))
                    handle.stroke(loop, with: .color(.oldGold), lineWidth: 7)
                    handle.stroke(loop, with: .color(.winterGold), lineWidth: 4)
                    var tail = Path()
                    tail.move(to: CGPoint(x: 43, y: 52))
                    tail.addLine(to: CGPoint(x: 12, y: 76)); tail.addLine(to: CGPoint(x: 24, y: 76))
                    tail.addLine(to: CGPoint(x: 28, y: 86)); tail.addLine(to: CGPoint(x: 49, y: 57))
                    tail.closeSubpath()
                    handle.fill(tail, with: .color(side ? .holly : .winterRed))
                }
                func metal(_ p: Path, left: Double, right: Double) {
                    c.fill(p, with: .linearGradient(Gradient(colors: [.oldGold, .winterGold, .winterCream, .winterGold, .oldGold]),
                                                    startPoint: CGPoint(x: left, y: 0), endPoint: CGPoint(x: right, y: 0)))
                }
                var bowl = Path()
                bowl.move(to: CGPoint(x: 21, y: 15)); bowl.addLine(to: CGPoint(x: 73, y: 15))
                bowl.addCurve(to: CGPoint(x: 52, y: 63), control1: CGPoint(x: 72, y: 50), control2: CGPoint(x: 63, y: 59))
                bowl.addLine(to: CGPoint(x: 53, y: 71)); bowl.addLine(to: CGPoint(x: 66, y: 78))
                bowl.addLine(to: CGPoint(x: 28, y: 78)); bowl.addLine(to: CGPoint(x: 41, y: 71))
                bowl.addLine(to: CGPoint(x: 42, y: 63))
                bowl.addCurve(to: CGPoint(x: 21, y: 15), control1: CGPoint(x: 31, y: 59), control2: CGPoint(x: 22, y: 50))
                metal(bowl, left: 21, right: 73)
                metal(Path(roundedRect: CGRect(x: 18, y: 12, width: 58, height: 7), cornerRadius: 3), left: 18, right: 76)
                metal(Path(roundedRect: CGRect(x: 26, y: 77, width: 42, height: 6), cornerRadius: 3), left: 26, right: 68)
                c.fill(Path(roundedRect: CGRect(x: 22, y: 83, width: 50, height: 8), cornerRadius: 3), with: .color(.letterInk))
                metal(Path(roundedRect: CGRect(x: 34, y: 85, width: 26, height: 4), cornerRadius: 1), left: 34, right: 60)
            }
            Image(systemName: "star.fill").foregroundStyle(Color.holly).font(.title3.bold()).offset(y: -11)
            StoryStar(size: 16).offset(x: -26, y: -34)
            StoryStar(size: 9).offset(x: 39, y: 10)
        }.accessibilityHidden(true)
    }
}
