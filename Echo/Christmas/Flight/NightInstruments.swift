import SwiftUI

/// The lights count cleared cities in the current level. The remaining
/// unlit lights still belong to this level, including the city in flight.
struct NightGauge: View {
    let depth: Int
    let score: Int
    let russian: Bool
    var promoted = false

    var body: some View {
        let level = City.nightLevel(at: depth)
        let speed = City.nightSpeedPercent(at: depth)
        let cleared = depth % City.citiesPerNightLevel
        HStack(spacing: 10) {
            Label("\(score)", systemImage: "infinity")
                .contentTransition(.numericText(value: Double(score)))
            Divider().overlay(Color.winterGold.opacity(0.65)).frame(height: 20)
            VStack(spacing: 3) {
                Text(russian ? "Ур. \(level)" : "Lv. \(level)")
                HStack(spacing: 3) {
                    ForEach(0..<City.citiesPerNightLevel, id: \.self) { step in
                        let lit = step < cleared
                        Capsule()
                            .fill(lit ? Color.winterGold : Color.snowBlue.opacity(0.28))
                            .frame(width: 12, height: 4)
                            .shadow(color: lit ? .orange : .clear, radius: 3)
                    }
                }
            }
            Divider().overlay(Color.winterGold.opacity(0.65)).frame(height: 20)
            Label("\(speed)%", systemImage: promoted ? "arrow.up.double" : "speedometer")
                .foregroundStyle(Color.winterGold)
        }
        .font(.system(.subheadline, design: .rounded, weight: .heavy)).monospacedDigit()
        .foregroundStyle(Color.winterCream).lineLimit(1).minimumScaleFactor(0.65)
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(LinearGradient.velvet, in: Capsule())
        .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.3))
        .shadow(color: promoted ? .orange.opacity(0.7) : .black.opacity(0.35), radius: promoted ? 10 : 4, y: 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(russian
            ? "За ночь подарков: \(score). Уровень \(level). Пройдено городов: \(cleared) из трёх. Скорость \(speed)%."
            : "\(score) gifts tonight. Level \(level). \(cleared) of three cities completed. Speed \(speed)%.")
    }
}

/// Leave the active score, lesson or level banner clear of awards.
struct MedalClearance: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

extension View {
    func reserveMedalSpace() -> some View {
        background {
            GeometryReader { bounds in
                Color.clear.preference(key: MedalClearance.self,
                                       value: bounds.frame(in: .named("flightAwards")).maxY)
            }
        }
    }
}

/// Lives above the flight switch so a medal earned on the last roof can
/// finish its animation across the watch transition and the next city.
struct FlightMedalRibbon: View {
    let book: FlightBook
    let clearance: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var queue: [FlightMedal] = []
    @State private var shining = false

    var body: some View {
        ZStack(alignment: .trailing) {
            if let medal = queue.first {
                HStack(spacing: 10) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(book.text("Medal earned", "Новая медаль"))
                            .font(.system(.caption2, design: .rounded, weight: .semibold))
                            .foregroundStyle(Color.snowBlue)
                        Text(medal.title(russian: book.russian))
                            .font(.system(.subheadline, design: .rounded, weight: .heavy))
                            .foregroundStyle(Color.winterGold)
                    }
                    .lineLimit(1).minimumScaleFactor(0.72)
                    ZStack {
                        if !reduce {
                            Circle().stroke(Color.winterGold, lineWidth: 1.4)
                                .scaleEffect(shining ? 1.6 : 0.92).opacity(shining ? 0 : 0.58)
                        }
                        FlightMedallion(medal: medal, earned: true, size: 39)
                            .scaleEffect(shining && !reduce ? 1.1 : 1)
                    }.frame(width: 40, height: 40)
                }
                .padding(.leading, 16).padding(.trailing, 7).padding(.vertical, 6)
                .background(LinearGradient.velvet, in: Capsule())
                .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 1.3))
                .shadow(color: shining ? Color.winterGold.opacity(0.7) : .black.opacity(0.4),
                        radius: shining ? 9 : 3, y: 2)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("flight.award.\(medal.id)")
                .id(medal)
                .transition(reduce ? .opacity : .move(edge: .trailing).combined(with: .opacity))
            }
        }
        .frame(maxWidth: 226, alignment: .trailing)
        .padding(.trailing, 10).padding(.top, max(67, clearance + 9))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .allowsHitTesting(false)
        .onChange(of: book.medals) { old, new in
            let additions = FlightMedal.allCases.filter { new.contains($0) && !old.contains($0) }
            withAnimation(reduce ? nil : .spring(duration: 0.38, bounce: 0.22)) { queue += additions }
        }
        .task(id: queue.first) {
            guard let medal = queue.first else { return }
            let name = medal.title(russian: book.russian)
            AccessibilityNotification.Announcement(book.text("Medal earned. ", "Новая медаль. ") + name).post()
            WinterSound.shared.play(.glint, rate: 1.14)
            do {
                withAnimation(reduce ? nil : .easeOut(duration: 0.35)) { shining = true }
                try await Task.sleep(for: .milliseconds(480))
                withAnimation(reduce ? nil : .easeInOut(duration: 0.4)) { shining = false }
                try await Task.sleep(for: .milliseconds(1520))
                guard queue.first == medal else { return }
                withAnimation(reduce ? nil : .easeOut(duration: 0.25)) { _ = queue.removeFirst() }
            } catch { return }
        }
    }
}
