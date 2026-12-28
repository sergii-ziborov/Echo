import SwiftUI

struct WatchMapsView: View {
    @State private var store = WatchStore.shared

    var body: some View {
        List(City.all) { city in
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
            }
            .disabled(!unlocked)
            .listRowBackground(WatchPlaque(accent: unlocked).opacity(unlocked ? 1 : 0.9))
        }
        .safeAreaInset(edge: .top, spacing: 6) {
            Label("\(store.progress.score)", systemImage: "trophy.fill")
                .font(.caption2.monospacedDigit()).foregroundStyle(Winter.gold).padding(.top, 13)
        }
        .scrollContentBackground(.hidden)
        .background { WatchSky() }
        .tint(Winter.gold)
        .navigationTitle(Winter.text("cities"))
#if DEBUG
        .onAppear { WatchCapture.signal("album") }
#endif
    }
}
