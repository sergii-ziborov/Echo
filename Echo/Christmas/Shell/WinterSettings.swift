import SwiftUI

struct SettingsView: View {
    @Bindable var book: FlightBook
    var allowReset = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var confirmReset = false
    @State private var detail: Detail?
    @State private var booted = false

    private enum Detail { case history, privacy, terms }

    var body: some View {
        Group {
            switch detail {
            case .history:
                if let history = book.history {
                    HistoryView(book: book, history: history, back: back)
                } else { workshop }
            case .privacy: WinterPolicy(back: back, book: book, privacy: true)
            case .terms: WinterPolicy(back: back, book: book, privacy: false)
            case nil: workshop
            }
        }
        .environment(\.locale, Locale(identifier: book.russian ? "ru_RU" : "en_US"))
        .onAppear {
            #if DEBUG
            guard !booted else { return }
            booted = true
            if CommandLine.arguments.contains("-history") { detail = .history }
            if CommandLine.arguments.contains("-policy") { detail = .privacy }
            if CommandLine.arguments.contains("-terms") { detail = .terms }
            #endif
        }
        .confirmationDialog(book.text("Erase all your journey postcards and routes?",
                                      "Удалить все открытки и маршруты путешествия?"),
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button(book.text("Reset journey", "Сбросить путешествие"), role: .destructive) { book.resetJourney() }
            Button(book.text("Cancel", "Отмена"), role: .cancel) {}
        } message: {
            Text(book.text("You keep your medals, Endless Night access, settings and ECHO history.",
                           "Медали, доступ к Бесконечной ночи, настройки и история ECHO сохранятся."))
        }
    }

    private func back() { navigate(nil) }
    private func navigate(_ page: Detail?) {
        withAnimation(reduced ? nil : .easeInOut(duration: 0.18)) { detail = page }
    }

    private var workshop: some View {
        StoryPage(book.text("Settings", "Настройки"), backLabel: book.text("Back", "Назад"), back: { dismiss() }) {
            StoryColumns {
                VStack(spacing: 16) {
                    language
                    unhurried
                    Soundboard(book: book)
                }
            } right: {
                VStack(spacing: 14) {
                    if book.history != nil {
                        Button { navigate(.history) } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    StoryArt("watchface").frame(width: 48, height: 48)
                                    StoryArt("past").frame(width: 50, height: 50).rotationEffect(.degrees(-19))
                                }.shadow(color: .brown.opacity(0.26), radius: 2, y: 2)
                                Text(book.text("ECHO history", "История ECHO"))
                                    .font(.system(.title3, design: .serif, weight: .bold))
                                Spacer()
                                Image(systemName: "chevron.right").font(.headline)
                            }
                            .foregroundStyle(Color.letterInk).padding(.vertical, 9).padding(.horizontal, 19)
                            .background(Bookplate().fill(LinearGradient.paper))
                            .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 1.7))
                            .shadow(color: .black.opacity(0.29), radius: 4, y: 4)
                        }.buttonStyle(.plain)
                    }
                    links
                    mapCredits
                }
            }
        }
    }

    private var mapCredits: some View {
        VStack(spacing: 7) {
            Text(book.text("Map credits", "Авторы карт"))
                .font(.system(.headline, design: .serif)).accessibilityAddTraits(.isHeader)
            Text(book.text("We simplified the city maps for Santa’s flights.",
                           "Мы упростили карты городов для полётов Санты."))
                .foregroundStyle(Color.snowBlue)
            Text("[© OpenStreetMap contributors](https://www.openstreetmap.org/copyright) · [ODbL](https://opendatacommons.org/licenses/odbl/1-0/)")
            Text("[OpenFreeMap](https://openfreemap.org) · [© OpenMapTiles](https://openmaptiles.org)")
            Link(book.text("Game map data", "Данные игровых карт"),
                 destination: URL(string: "https://github.com/sergii-ziborov/Echo/tree/main/docs/cities/maps")!)
                .fontWeight(.semibold).frame(minHeight: 44)
        }
        .tint(.winterGold).font(.system(.footnote, design: .rounded))
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 15).padding(.top, 14)
        .frame(maxWidth: .infinity)
        .background(Color.polarNight.opacity(0.76), in: RoundedRectangle(cornerRadius: 20))
    }

    private var language: some View {
        VStack(spacing: 9) {
            StoryHeading(title: book.text("Language", "Язык"))
            let keys = ["automatic", "en", "ru"]
            StoryChoice(options: [book.text("Automatic", "Системный"), "English", "Русский"],
                        selected: keys.firstIndex(of: book.language) ?? 0) { index in
                book.language = keys[index]
            }
        }
    }

    private var unhurried: some View {
        StoryPanel {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 11) {
                    ZStack {
                        Circle().fill(Color.polarNight.opacity(0.4)).frame(width: 57, height: 57)
                        Image(systemName: "moon.fill").font(.system(size: 22))
                            .foregroundStyle(LinearGradient.brass).offset(x: -12, y: -13)
                        StoryStar(size: 8).offset(x: 8, y: -19)
                        StoryArt("lit3").frame(width: 52, height: 52).offset(x: 3, y: 6)
                    }.frame(width: 58, height: 56).accessibilityHidden(true)
                    Text(book.text("Unhurried", "Без спешки"))
                        .font(.system(.title3, design: .serif, weight: .heavy)).lineLimit(2).minimumScaleFactor(0.72)
                    Spacer(minLength: 0)
                    StorySwitch(on: book.relaxed)
                }.contentShape(Rectangle())
                    .onTapGesture { book.relaxed.toggle() }
                    .accessibilityRepresentation {
                        Toggle(book.text("Unhurried", "Без спешки"), isOn: $book.relaxed)
                    }
                Text(book.text(
                    "Lift your finger to stop time. Unlimited rewinds, no jets. Applies from your next flight, except in Endless Night.",
                    "Отпустите палец, чтобы остановить время. Отмотки без лимита, перехватчиков нет. Действует со следующего полёта, кроме Бесконечной ночи."
                ))
                .font(.system(.footnote, design: .rounded, weight: .medium))
                .lineSpacing(2).foregroundStyle(Color.snowBlue).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var links: some View {
        VStack(spacing: 14) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 11))
            layout {
                Link(destination: URL(string: "https://apps.apple.com/app/id6811673094?action=write-review")!) {
                    HStack(spacing: 5) {
                        Image(systemName: "star.fill").font(.footnote)
                        Text(book.text("Rate game", "Оценить игру"))
                            .font(.system(.subheadline, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.68)
                    }
                }
                Link(destination: URL(string: "mailto:sergii.ziborov@gmail.com")!) {
                    HStack(spacing: 5) {
                        Image(systemName: "envelope.fill").font(.footnote)
                        Text(book.text("Support", "Поддержка"))
                            .font(.system(.subheadline, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.68)
                    }
                }
            }.buttonStyle(StoryButtonStyle(secondary: true))
            VStack(spacing: 0) {
                policyLink(book.text("Privacy policy", "Конфиденциальность"), "hand.raised.fill", .privacy)
                Rectangle().fill(Color.snowBlue.opacity(0.18)).frame(height: 1).padding(.horizontal, 15)
                policyLink(book.text("Terms of use", "Условия использования"), "doc.text.fill", .terms)
            }
            .background(Color.polarNight.opacity(0.76), in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.snowBlue.opacity(0.20)))
            if allowReset {
                Button { confirmReset = true } label: {
                    Label(book.text("Reset journey", "Сбросить путешествие"), systemImage: "arrow.counterclockwise")
                        .font(.callout.weight(.medium)).foregroundStyle(Color(red: 1, green: 0.766, blue: 0.65))
                        .padding(.horizontal, 16).frame(minHeight: 44)
                        .background(Color.polarNight.opacity(0.79), in: Capsule())
                }.buttonStyle(.plain)
            }
        }
    }

    private func policyLink(_ title: String, _ icon: String, _ destination: Detail) -> some View {
        Button { navigate(destination) } label: {
            HStack(spacing: 11) {
                Image(systemName: icon).foregroundStyle(Color.winterGold).frame(width: 21)
                Text(title).font(.system(.callout, design: .rounded, weight: .semibold)).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold())
            }
            .foregroundStyle(Color.winterCream).padding(.horizontal, 17).frame(minHeight: 50)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct StorySwitch: View {
    let on: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        ZStack(alignment: on ? .trailing : .leading) {
            Capsule().fill(on ? Color.spruce : Color.polarNight.opacity(0.79))
            Capsule().strokeBorder(on ? Color.winterGold : Color.snowBlue.opacity(0.49), lineWidth: 1.2)
            Circle().fill(on ? LinearGradient.paper : LinearGradient(colors: [.snowBlue, .white],
                                                                        startPoint: .top, endPoint: .bottom))
                .overlay {
                    Image(systemName: on ? "checkmark" : "minus").font(.system(size: 10, weight: .black))
                        .foregroundStyle(on ? Color.spruce : Color.storyBlue)
                }.padding(3).shadow(color: .black.opacity(0.35), radius: 1, y: 1.5)
        }
        .frame(width: 47, height: 27)
        .animation(reduced ? nil : .spring(duration: 0.23), value: on)
        .accessibilityHidden(true)
    }
}

private struct Soundboard: View {
    @Bindable var book: FlightBook
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var adjustment: Double?

    var body: some View {
        VStack(spacing: 10) {
            StoryHeading(title: book.text("Sound and touch", "Звук и отклик"))
            let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2)
            LazyVGrid(columns: columns, spacing: 10) {
                control("music.note.list", book.text("Music", "Музыка"), $book.music)
                control("bell.fill", book.text("Sound effects", "Эффекты"), $book.sound)
                control("clock.fill", book.text("Clock ticking", "Тиканье часов"), $book.ticking)
                control("waveform", book.text("Haptics", "Вибрация"), $book.haptics)
            }
            volume
        }
    }

    private func control(_ symbol: String, _ label: String, _ binding: Binding<Bool>) -> some View {
        let on = binding.wrappedValue
        return Button { binding.wrappedValue.toggle() } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 2) {
                    Image(systemName: symbol)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(on ? Color.winterGold : Color.snowBlue)
                    Spacer()
                    StorySwitch(on: on)
                }
                Text(label).font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.winterCream).multilineTextAlignment(.leading)
                    .lineLimit(typeSize.isAccessibilitySize ? 3 : 2).minimumScaleFactor(0.78)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background {
                RoundedRectangle(cornerRadius: 19)
                    .fill(on ? LinearGradient(colors: [Color(red: 0.087, green: 0.351, blue: 0.376),
                                                        Color(red: 0.048, green: 0.198, blue: 0.274)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing) :
                              LinearGradient(colors: [Color.storyBlue, Color.polarNight], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 19)
                        .strokeBorder(on ? Color.winterGold.opacity(0.61) : Color.snowBlue.opacity(0.28), lineWidth: 1.1))
                    .shadow(color: Color.polarNight.opacity(0.35), radius: 3, y: 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(label, isOn: binding) }
    }

    private var volume: some View {
        let value = adjustment ?? book.volume
        return HStack(spacing: 11) {
            Image(systemName: "speaker.fill").font(.subheadline)
            GeometryReader { geo in
                let span = max(1, geo.size.width - 24)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.polarNight).frame(height: 8)
                        .overlay(Capsule().strokeBorder(Color.snowBlue.opacity(0.25)))
                    Capsule().fill(LinearGradient.brass).frame(width: 12 + span * value, height: 8)
                    Circle().fill(LinearGradient.paper).frame(width: 24, height: 24)
                        .overlay(Circle().strokeBorder(LinearGradient.brass, lineWidth: 2))
                        .overlay(Image(systemName: "snowflake").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.storyBlue))
                        .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
                        .offset(x: span * value)
                }
                .frame(height: 44).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { gesture in adjustment = min(1, max(0, (gesture.location.x - 12) / span)) }
                    .onEnded { gesture in
                        book.volume = min(1, max(0, (gesture.location.x - 12) / span))
                        adjustment = nil
                    })
            }.frame(height: 44)
            Image(systemName: "speaker.wave.3.fill").font(.subheadline)
        }
        .foregroundStyle(Color.winterCream).padding(.horizontal, 15)
        .background(Color.polarNight.opacity(0.59), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(book.text("Volume", "Громкость"))
        .accessibilityValue(value.formatted(.percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: book.volume = min(1, book.volume + 0.05)
            case .decrement: book.volume = max(0, book.volume - 0.05)
            @unknown default: break
            }
        }
    }
}

private struct HistoryView: View {
    let book: FlightBook
    let history: EchoHistory
    let back: () -> Void
    var body: some View {
        StoryPage(book.text("ECHO history", "История ECHO"), backLabel: book.text("Settings", "Настройки"), back: back) {
            VStack(spacing: 17) {
                ZStack {
                    Ellipse().stroke(Color.winterGold.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
                        .frame(width: 213, height: 60).rotationEffect(.degrees(-15))
                    StoryArt("watchface").frame(width: 116, height: 116)
                    StoryArt("past").frame(width: 87, height: 87).rotationEffect(.degrees(-19))
                        .shadow(color: Color.winterInk, radius: 5, y: 6)
                    StoryStar(size: 20).offset(x: -88, y: 7)
                    StoryStar(size: 13).offset(x: 88, y: -27)
                }.frame(height: 129)
                StoryPanel(paper: true) {
                    VStack(spacing: 12) {
                        statistic("map.fill", book.text("Maps completed", "Карт пройдено"), String(history.levels))
                        statistic("star.fill", book.text("Stars", "Звёзды"), String(history.stars))
                        statistic("applewatch", book.text("Watch maps", "Карты Watch"), String(history.wrist))
                        statistic("arrow.down.to.line", book.text("Best depth", "Лучшая глубина"), String(history.deepest))
                        if let time = history.bestTime {
                            statistic("stopwatch.fill", book.text("Fastest run", "Лучшее время"),
                                      time.formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: book.russian ? "ru_RU" : "en_US"))) + book.text(" s", " с"))
                        }
                    }
                }
                Text(book.text("Your original ECHO results are safe here. The old maps are no longer playable.",
                               "Здесь сохранены результаты ECHO. Старые карты больше недоступны для игры."))
                    .font(.callout).foregroundStyle(Color.winterCream).multilineTextAlignment(.center)
                    .padding(.horizontal, 15).shadow(color: .black, radius: 4)
            }.frame(maxWidth: 560)
        }
    }

    private func statistic(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 11) {
            Image(systemName: icon).frame(width: 23).foregroundStyle(Color.holly)
            Text(title).font(.system(.body, design: .rounded, weight: .medium))
            Spacer()
            Text(value).font(.system(.title3, design: .serif, weight: .heavy)).monospacedDigit()
        }.frame(minHeight: 37).accessibilityElement(children: .combine)
    }
}
