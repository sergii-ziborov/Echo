import SwiftUI

struct WatchMapsView: View {
    @State private var store = WatchStore.shared

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 7) {
                HStack(spacing: 5) {
                    NavigationLink(value: WristRoute.story) {
                        Label(WristStory.name, systemImage: "book.fill")
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(Winter.cream)
                            .lineLimit(1).minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(WatchPlaque(accent: true, radius: 20))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(WristStory.title)
                    Label("\(store.progress.score)", systemImage: "trophy.fill")
                        .font(.caption2.monospacedDigit()).foregroundStyle(Winter.gold)
                        .lineLimit(1).minimumScaleFactor(0.64)
                        .accessibilityLabel(WristStory.ru ? "Очки" : "Score")
                        .accessibilityValue(Text("\(store.progress.score)"))
                }
                .padding(.horizontal, 3)
                ForEach(City.all) { city in
                    let unlocked = store.progress.isOpen(city)
                    let best = store.progress.best(city, relaxed: store.relaxed)
                    NavigationLink(value: WristRoute.map(city.number)) {
                        HStack(spacing: 6) {
                            Winter.image(Winter.landmark(city)).resizable().scaledToFit()
                                .frame(width: 35, height: 38)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Winter.city(city)).font(.system(.body, design: .rounded, weight: .semibold))
                                    .lineLimit(2).minimumScaleFactor(0.7)
                                if let best {
                                    Label(String(format: Winter.text("distance"), Int(best.rounded())),
                                          systemImage: store.progress.clean[city.id] != nil ? "seal.fill" : "checkmark.circle.fill")
                                        .font(.caption2).foregroundStyle(Winter.gold)
                                } else if store.progress.completed.contains(city.id) {
                                    Label(Winter.text("complete"), systemImage: "checkmark.circle.fill")
                                        .font(.caption2).foregroundStyle(Winter.gold)
                                } else if !unlocked {
                                    Label(Winter.text("locked"), systemImage: "lock.fill")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .frame(maxWidth: .infinity, minHeight: 51, alignment: .leading)
                        .background(WatchPlaque(accent: unlocked).opacity(unlocked ? 1 : 0.9))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!unlocked)
                }
            }
            .padding(.horizontal, 2).padding(.bottom, 10)
        }
        .background { WatchSky() }
        .tint(Winter.gold)
        .navigationTitle(Winter.text("cities"))
#if DEBUG
        .onAppear { WatchCapture.signal("album") }
#endif
    }
}

/// A short edition for the Digital Crown. The phone is not required.
struct WristStory: View {
    static var ru: Bool { Bundle.main.preferredLocalizations.first?.hasPrefix("ru") == true }
    static var name: String { ru ? "Сказка" : "Story" }
    static var title: String { ru ? "Ещё одна минута" : "One More Minute" }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Winter.image("TillyWrist").resizable().scaledToFill()
                    .frame(width: 87, height: 87).clipShape(Circle())
                    .overlay(Circle().strokeBorder(Winter.gold, lineWidth: 2))
                    .accessibilityHidden(true)
                Text(Self.title).font(.system(.headline, design: .serif, weight: .bold))
                    .multilineTextAlignment(.center).foregroundStyle(Winter.gold)
                    .accessibilityAddTraits(.isHeader)
                paragraph(
                    "Every winter Tilly the clockmaker made two mugs of cocoa. Santa’s was always cold by the time he got home.",
                    "Каждую зиму часовщица Тилли варила две кружки какао. К возвращению Санты его какао всегда остывало."
                )
                paragraph(
                    "At 11:59 the stuck lift opened. Out fell a sack of letters.\n\n“Santa! One minute left and thirty towns to go!”",
                    "В 23:59 заевший лифт открылся. Из него выпал мешок писем.\n\n— Санта! Осталась минута, а у нас ещё тридцать городов!"
                )
                illustration("watchface")
                paragraph(
                    "“Give me the end of that minute, Tilly. Let’s tie it in a loop!”\n\nWith a thread of gold, Tilly joined Santa’s watch to the one on her hat. Now they could talk across the sky.",
                    "— Тилли, дай мне кончик этой минуты. Завяжем её в петельку!\n\nТилли связала часы Санты и часики на шапке золотой нитью. Теперь она слышала Санту даже за облаками."
                )
                illustration("past")
                paragraph(
                    "“Santa! A silver sleigh is following you!”\n\n“It’s me, Tilly. A few seconds ago.”\n\n“Don’t meet nose to nose! You’ll both say ‘After you’ till spring!”",
                    "— Санта! За тобой летят серебряные сани!\n\n— Это я, Тилли. Пару секунд назад.\n\n— Только не встретьтесь нос к носу! Будете друг друга пропускать до весны!"
                )
                paragraph(
                    "If the sleighs bumped, Tilly could pull time back three seconds. When the last window lit up, a knot kept the presents safe. Santa wound the watch back for the next town.",
                    "При столкновении Тилли могла отмотать три секунды. Вспыхивало последнее окно, и узелок закреплял подарки. Санта переводил стрелки назад и летел дальше."
                )
                illustration("lit1")
                paragraph(
                    "In Santa Fe the thirtieth stitch lit up. Tilly let go. A floorboard creaked. Santa was home. Steam curled above both mugs.\n\n“I’ve never seen you blow on your cocoa before.”\n\nThat year, Santa washed the mugs.",
                    "В Санта-Фе зажёгся тридцатый стежок. Тилли отпустила нить. Скрипнула половица. Санта был дома! Над обеими кружками вился пар.\n\n— Никогда ещё не видела, как ты дуешь на какао.\n\nВ тот год кружки мыл Санта."
                )
            }
            .padding(.horizontal, 5).padding(.bottom, 14)
        }
        .background(LinearGradient(colors: [Winter.pine, Winter.sky], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .navigationTitle(Self.name)
        .tint(Winter.gold)
#if DEBUG
        .onAppear { WatchCapture.signal("story") }
#endif
    }

    private func illustration(_ key: String) -> some View {
        Winter.image(key).resizable().scaledToFit().frame(width: 62, height: 57)
            .accessibilityHidden(true)
    }

    private func paragraph(_ en: String, _ ru: String) -> some View {
        Text(Self.ru ? ru : en)
            .font(.system(.body, design: .serif))
            .foregroundStyle(Winter.cream)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
