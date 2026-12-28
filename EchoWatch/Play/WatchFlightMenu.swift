import SwiftUI

struct WatchFlightMenu: View {
    let phase: WristFrame.Phase
    let canRewind: Bool
    let final: Bool
    let remote: Bool
    let resume: () -> Void
    let retry: () -> Void
    let rewind: () -> Void
    let next: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var visibility
    @State private var winding = false

    var body: some View {
        ZStack {
            Winter.sky.opacity(0.88)
            VStack(spacing: 6) {
                if phase == .won {
                    ZStack {
                        Winter.image("watchface").resizable().scaledToFit()
                        Capsule().fill(Winter.sky).frame(width: 2, height: 15)
                            .offset(y: -7.5).rotationEffect(.degrees(winding ? -480 : 60))
                    }
                    .frame(width: 49, height: 49)
                    .accessibilityHidden(true)
                    .onAppear {
                        if !reduced { withAnimation(.easeInOut(duration: 0.88)) { winding = true } }
                    }
                }
                Text(Winter.text(title))
                    .font(.system(.headline, design: .serif, weight: .semibold))
                    .foregroundStyle(Winter.gold)
                    .lineLimit(2).multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                if phase == .crashed, canRewind {
                    button("rewind", "digitalcrown.arrow.counterclockwise", action: rewind)
                        .background(Winter.pine, in: Capsule())
                }
                if phase != .won {
                HStack(spacing: 4) {
                    if phase == .paused {
                        button("resume", "play.fill", action: resume)
                    } else {
                        button("retry", "arrow.counterclockwise", action: retry)
                    }
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").frame(width: 37, height: 37)
                            .background(.white.opacity(0.18), in: Circle())
                    }
                    .accessibilityLabel(Winter.text("close"))
                }
                }
            }
            .padding(.top, 15)
            .padding(.horizontal, 13)
            .buttonStyle(.plain)
        }
        .task(id: visibility) {
            guard phase == .won, !remote, visibility == .active else { return }
            do {
                try await Task.sleep(for: .milliseconds(reduced ? 650 : 1_050))
                if !Task.isCancelled { next() }
            } catch {}
        }
    }

    private var title: String {
        switch phase {
        case .won: final ? "final" : "complete"
        case .crashed: "crash"
        default: "pause"
        }
    }

    private func button(_ key: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                Text(Winter.text(key)).lineLimit(1).minimumScaleFactor(0.65)
            }
            .font(.system(.footnote, design: .rounded, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 37)
            .background(key == "rewind" ? Winter.pine : Winter.berry, in: Capsule())
        }
    }
}
