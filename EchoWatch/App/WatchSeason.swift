import SwiftUI

struct WatchSeason: View {
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        TimelineView(.periodic(from: .now, by: reduced ? 60 : 1)) { tick in
            let date = tick.date
            let calendar = gregorian
            let time = calendar.dateComponents([.hour, .minute, .second], from: date)
            let minute = Double(time.minute ?? 0)
            HStack(spacing: 5) {
                ZStack {
                    Winter.image("watchface").resizable().scaledToFit()
                    hand(length: 10, width: 1.8, angle: 30 * Double(time.hour ?? 0) + minute / 2)
                    hand(length: 14, width: 1.3, angle: 6 * minute)
                    if !reduced {
                        hand(length: 15, width: 0.8, angle: 6 * Double(time.second ?? 0), tint: Winter.berry)
                    }
                    Circle().fill(Winter.gold).frame(width: 3, height: 3)
                }
                .frame(width: 48, height: 48)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(Winter.text("newYear"))
                        .font(.system(.caption2, design: .rounded, weight: .medium))
                        .foregroundStyle(Winter.cream.opacity(0.85))
                    Text(countdown(date, calendar))
                        .monospacedDigit()
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(Winter.gold)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var gregorian: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = .autoupdatingCurrent
        return value
    }

    private func hand(length: CGFloat, width: CGFloat, angle: Double, tint: Color = Winter.sky) -> some View {
        Capsule().fill(tint).frame(width: width, height: length)
            .offset(y: -length / 2).rotationEffect(.degrees(angle))
    }

    private func countdown(_ date: Date, _ calendar: Calendar) -> String {
        guard let end = calendar.dateInterval(of: .year, for: date)?.end else { return "—" }
        let total = Int(ceil(max(0, end.timeIntervalSince(date))))
        let days = String(format: Winter.text("days"), total / 86_400)
        let clock = String(format: "%02d:%02d", total / 3_600 % 24, total / 60 % 60)
        return days + " " + clock + (reduced ? "" : String(format: ":%02d", total % 60))
    }
}

/// Keep the small controls on top of a scenic, low-contrast snow line.
struct WatchSky: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var drifting = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [Winter.sky, Winter.pine, Winter.sky], startPoint: .top, endPoint: .bottom)
                Winter.image("village")
                    .resizable().scaledToFit()
                    .frame(width: geo.size.width * 1.12, height: geo.size.width * 1.12)
                    .offset(y: geo.size.width * 0.36)
                    .opacity(0.78)
                ForEach(0..<22) { index in
                    let radius = CGFloat(1 + index % 3)
                    Circle().fill(.white.opacity(0.32))
                        .frame(width: radius, height: radius)
                        .position(x: geo.size.width * CGFloat(index * 83 % 97) / 97,
                                  y: geo.size.height * CGFloat(index * 43 % 97) / 97)
                        .offset(x: drifting ? 5 : 0, y: drifting ? 10 : 0)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            guard !reduced else { return }
            withAnimation(.easeInOut(duration: 5).repeatForever()) { drifting = true }
        }
    }
}

/// A tiny brass bezel that stays legible on the 40 mm face.
struct WatchPlaque: View {
    var accent = false
    var red = false
    var radius: CGFloat = 17

    var body: some View {
        let top = red ? Color(red: 0.93, green: 0.25, blue: 0.23) : accent ? Winter.pine : Winter.sky
        let lower = red ? Color(red: 0.55, green: 0.04, blue: 0.13) : Color(red: 0.04, green: 0.12, blue: 0.21)
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(LinearGradient(colors: [top, lower], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Winter.cream, Winter.gold, .brown, Winter.gold],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: 1.05)
                    .opacity(red || accent ? 1 : 0.34)
            }
            .allowsHitTesting(false)
    }
}
