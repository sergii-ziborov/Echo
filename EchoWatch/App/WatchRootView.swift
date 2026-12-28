import SwiftUI

enum WristRoute: Hashable {
    case maps, map(Int), remote, settings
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
                .background(Winter.berry.gradient, in: Capsule())
                .overlay(Capsule().stroke(Winter.gold.opacity(0.7), lineWidth: 1))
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
                .background(Winter.sky.opacity(0.9), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.21)))
        }
        .accessibilityLabel(Winter.text(key))
        .buttonStyle(.plain)
    }

    private var settings: some View {
        List {
            Section {
                Toggle(Winter.text("relaxed"), isOn: $store.relaxed)
            } footer: { Text(Winter.text("relaxedInfo")) }
            Toggle(Winter.text("haptics"), isOn: $store.haptics)
            Text(Winter.text("guidance")).font(.footnote)
            Button(Winter.text("reset"), role: .destructive) { resetRequested = true }
                .confirmationDialog(Winter.text("resetInfo"), isPresented: $resetRequested, titleVisibility: .visible) {
                    Button(Winter.text("reset"), role: .destructive) {
                        do { try store.reset() } catch { resetFailed = true }
                    }
                }
                .alert(Winter.text("saveIssue"), isPresented: $resetFailed) {
                    Button(Winter.text("ok")) { resetFailed = false }
                }
        }
        .navigationTitle(Winter.text("settings"))
    }

#if DEBUG
    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-wrist-map"), index + 1 < args.count,
           let number = Int(args[index + 1]), (1...City.all.count).contains(number) {
            path = [.maps, .map(number)]
        } else if args.contains("-wrist-remote") {
            path = [.remote]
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
