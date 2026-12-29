import SwiftUI

enum WristRoute: Hashable {
    case maps, map(Int), remote, settings, story
}

struct WatchRootView: View {
    @State private var store = WatchStore.shared
    @State private var path: [WristRoute] = []
    @State private var resetRequested = false
    @State private var resetFailed = false

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                WatchSky()
                ViewThatFits(in: .vertical) {
                    content
                    ScrollView { content }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: WristRoute.self) { route in
                switch route {
                case .maps: WatchMapsView()
                case .story: WristStory()
                case .map(let number):
                    WatchRunView(city: City.all[number - 1]) { path = [.maps] }
                case .remote: WatchRemoteView()
                case .settings: settings
                }
            }
            .alert("Santa’s Time Loop", isPresented: $store.showMigration) {
                Button(Winter.text("ok")) { store.showMigration = false }
            } message: { Text(Winter.text("legacy")) }
        }
#if DEBUG
        .onAppear(perform: applyLaunchArguments)
#endif
    }

    private var content: some View {
        VStack(spacing: 5) {
            HStack(spacing: 1) {
                Winter.image("sleigh").resizable().scaledToFit().frame(width: 32, height: 24)
                    .accessibilityHidden(true)
                Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Santa’s Time Loop")
                    .font(.system(.headline, design: .serif, weight: .bold))
                    .foregroundStyle(Winter.cream)
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
            WatchSeason()
            NavigationLink(value: store.clears == City.all.count ? WristRoute.maps : .map(store.current.number)) {
                HStack(spacing: 5) {
                    Image(systemName: "play.fill").font(.caption)
                    Text(Winter.text(store.clears == City.all.count ? "cities" : store.clears == 0 ? "play" : "continue"))
                        .font(.system(.body, design: .rounded, weight: .bold))
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 38)
                .foregroundStyle(Winter.cream)
                .background(WatchPlaque(red: true, radius: 24))
                .overlay(Capsule().inset(by: 3.5).stroke(Winter.cream.opacity(0.35),
                                                         style: StrokeStyle(lineWidth: 0.65, dash: [2, 3])))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 9)
            HStack(spacing: 9) {
                shortcut(.maps, "map.fill", "cities")
                shortcut(.remote, "iphone.radiowaves.left.and.right", "remote")
                shortcut(.settings, "gearshape.fill", "settings")
            }
        }
        .padding(.horizontal, 4)
    }

    private func shortcut(_ route: WristRoute, _ symbol: String, _ key: String) -> some View {
        NavigationLink(value: route) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 37, height: 37)
                .foregroundStyle(Winter.gold)
                .background(WatchPlaque(accent: true, radius: 22))
        }
        .accessibilityLabel(Winter.text(key))
        .buttonStyle(.plain)
    }

    private var settings: some View {
        ZStack {
            WatchSky()
            ScrollView {
                VStack(spacing: 8) {
                    switchRow("relaxed", "snowflake", $store.relaxed)
                    help(Winter.text("relaxedInfo"))
                    switchRow("haptics", "waveform", $store.haptics)
                    help(Winter.text("guidance"))
                    Button(role: .destructive) { resetRequested = true } label: {
                        Text(Winter.text("reset")).multilineTextAlignment(.center)
                            .font(.system(.footnote, design: .rounded, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 41)
                            .foregroundStyle(Winter.cream)
                            .background(WatchPlaque(red: true))
                    }.buttonStyle(.plain)
                    .confirmationDialog(Winter.text("resetInfo"), isPresented: $resetRequested, titleVisibility: .visible) {
                        Button(Winter.text("reset"), role: .destructive) {
                            do { try store.reset() } catch { resetFailed = true }
                        }
                    }
                    .alert(Winter.text("saveIssue"), isPresented: $resetFailed) {
                        Button(Winter.text("ok")) { resetFailed = false }
                    }
                    mapCredits
                }.padding(.horizontal, 3).padding(.bottom, 12)
            }
        }
        .navigationTitle(Winter.text("settings"))
        .tint(Winter.gold)
#if DEBUG
        .onAppear { WatchCapture.signal("settings") }
#endif
    }

    private var mapCredits: some View {
        VStack(spacing: 7) {
            Text(Winter.text("mapCredits")).font(.headline).accessibilityAddTraits(.isHeader)
            Text(Winter.text("mapNote"))
            Text("[© OpenStreetMap contributors](https://www.openstreetmap.org/copyright) · [ODbL](https://opendatacommons.org/licenses/odbl/1-0/)")
            Text("[OpenFreeMap](https://openfreemap.org) · [© OpenMapTiles](https://openmaptiles.org)")
            Link(Winter.text("mapData"),
                 destination: URL(string: "https://github.com/sergii-ziborov/Echo/tree/main/docs/cities/maps")!)
                .buttonStyle(.plain).foregroundStyle(Winter.gold).frame(minHeight: 38)
        }
        .font(.system(.footnote, design: .rounded)).foregroundStyle(Winter.cream).tint(Winter.gold)
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        .padding(9).frame(maxWidth: .infinity)
        .background(Winter.sky.opacity(0.85), in: RoundedRectangle(cornerRadius: 13))
    }

    private func help(_ description: String) -> some View {
        Text(description).font(.system(.footnote, design: .rounded)).foregroundStyle(Winter.cream)
            .frame(maxWidth: .infinity, alignment: .leading).padding(9)
            .background(Winter.sky.opacity(0.85), in: RoundedRectangle(cornerRadius: 13))
    }

    private func switchRow(_ key: String, _ icon: String, _ active: Binding<Bool>) -> some View {
        Toggle(isOn: active) {
            HStack(spacing: 4) {
                Image(systemName: icon).foregroundStyle(Winter.gold).accessibilityHidden(true)
                Text(Winter.text(key)).foregroundStyle(Winter.cream).minimumScaleFactor(0.75)
            }.font(.system(.footnote, design: .rounded, weight: .semibold))
        }.tint(.teal).padding(.horizontal, 9).frame(minHeight: 47)
            .background(WatchPlaque(accent: true))
    }

#if DEBUG
    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-wrist-map"), index + 1 < args.count,
           let number = Int(args[index + 1]), (1...City.all.count).contains(number) {
            path = [.maps, .map(number)]
        } else if args.contains("-wrist-remote") {
            path = [.remote]
        } else if args.contains("-wrist-settings") {
            path = [.settings]
        } else if args.contains("-wrist-story") {
            path = [.maps, .story]
        } else if args.contains("-wrist-maps") {
            path = [.maps]
        } else {
            WatchCapture.signal("home")
        }
    }
#endif
}

#if DEBUG
/// Explicit opt-in launch arguments allow simctl to wait for an actual rendered
/// scene instead of guessing a delay on slow simulator hosts.
enum WatchCapture {
    static func signal(_ state: String) {
        guard ProcessInfo.processInfo.arguments.contains("-wrist-capture") else { return }
        let file = URL.documentsDirectory.appending(path: "watch-capture-\(state)")
        try? Data(state.utf8).write(to: file, options: .atomic)
    }
}
#endif
