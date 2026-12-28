import SwiftUI

/// Relative drag matches the previous wrist controller, including the same
/// dead zone and y-axis inversion. The release hook also runs on interruption.
struct WatchGesture: ViewModifier {
    let steer: (Vec2?) -> Void
    let rewind: () -> Void
    @State private var crown = 0.0
    @State private var pull = 0.0
    @GestureState private var dragging = false
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .gesture(DragGesture(minimumDistance: 0)
                .updating($dragging) { _, active, _ in active = true }
                .onChanged { value in
                    let delta = value.translation
                    let length = max(26, hypot(delta.width, delta.height))
                    steer(Vec2(x: delta.width / length, y: -delta.height / length))
                })
            .onChange(of: dragging) { _, active in if !active { steer(nil) } }
            .onChange(of: scenePhase) { _, phase in if phase != .active { steer(nil) } }
            .onDisappear { steer(nil) }
            .focusable()
            .digitalCrownRotation($crown, from: 0, through: 100, by: 0.05,
                                  sensitivity: .medium, isContinuous: true, isHapticFeedbackEnabled: false)
            .onChange(of: crown) { old, new in
                let difference = new - old
                let step = difference > 50 ? difference - 100 : difference < -50 ? difference + 100 : difference
                pull = step < 0 ? pull + step : 0
                if pull < -1.2 { pull = 0; rewind() }
            }
    }
}
