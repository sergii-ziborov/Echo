import SpriteKit
import SwiftUI

struct WatchRemoteView: View {
    @State private var link = WatchLink.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var visibility

    var body: some View {
        ZStack {
            Winter.sky
            if let frame = link.receiver.latest {
                let city = City.all[frame.cityNumber - 1]
                VStack(spacing: 0) {
                    RemoteHUD(count: frame.delivered.nonzeroBitCount, total: city.houses.count,
                              second: frame.echoSecond, pause: { link.send(.pause) })
                    WristTownView(city: city, provider: { [weak link] _ in link?.receiver.latest })
                        .id(frame.run)
                        .modifier(WatchGesture(steer: link.steer, rewind: rewind))
                        .overlay { if frame.phase == .ready { WristHint(city: city) } }
                }
                if !frame.phase.acceptsInput {
                    WatchFlightMenu(phase: frame.phase, canRewind: frame.canRewind, final: false,
                                    remote: true, resume: { link.send(.pause) }, retry: { link.send(.retry) },
                                    rewind: rewind, next: {})
                }
            } else { WatchSky(); waiting }
        }
        .ignoresSafeArea()
        .toolbar(.hidden, for: .navigationBar)
        .task(id: visibility) {
            guard visibility == .active else { link.disconnect(); return }
            link.connect()
            while !Task.isCancelled {
                link.poll()
                do { try await Task.sleep(for: .milliseconds(65)) } catch { break }
            }
        }
        .onDisappear { link.disconnect() }
    }

    private var waiting: some View {
        VStack(spacing: 6) {
            Image(systemName: "iphone.radiowaves.left.and.right")
                .font(.title2).foregroundStyle(Winter.gold)
            Text(Winter.text(link.incompatible ? "update" : link.reachable ? "phone" : "connect"))
                .font(.footnote).multilineTextAlignment(.center).minimumScaleFactor(0.8).shadow(radius: 2)
            Button { dismiss() } label: {
                Text(Winter.text("close")).foregroundStyle(Winter.cream)
                    .frame(maxWidth: .infinity, minHeight: 36).background(WatchPlaque(red: true))
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 13)
        .padding(.top, 20)
    }

    private func rewind() {
        guard let frame = link.receiver.latest, frame.phase == .crashed, frame.canRewind else { return }
        link.send(.rewind)
    }
}
